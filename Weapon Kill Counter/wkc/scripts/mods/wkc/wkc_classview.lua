local mod = get_mod("wkc")

local UIWorkspaceSettings = require("scripts/settings/ui/ui_workspace_settings")
local UIWidget = require("scripts/managers/ui/ui_widget")
local UIRenderer = require("scripts/managers/ui/ui_renderer")
local UIWorldSpawner = require("scripts/managers/ui/ui_world_spawner")
local ButtonPassTemplates = require("scripts/ui/pass_templates/button_pass_templates")

local SIDE = 100
local WIDTH = 1920 - SIDE * 2
local PANEL_Y = 172
local INSET = 45
local CONTENT_W = WIDTH - INSET * 2
local TAB_H, TAB_GAP, STRIP_PAD = 52, 6, 8
local STRIP_Y, STRIP_H = 22, TAB_H + STRIP_PAD * 2
local HEADER_Y, HEADER_H, COLUMN_H = STRIP_Y + STRIP_H + 8, 34, 46
local ROW_Y, ROW_H, ROW_PITCH, ROWS = HEADER_Y + COLUMN_H + 6, 42, 46, 13
local ROWS_AREA_H = ROWS * ROW_PITCH - (ROW_PITCH - ROW_H)
local NAV_W, NAV_H, NAV_GAP, PAGE_TEXT_H = 88, 46, 18, 28
local NAV_Y = ROW_Y + ROWS_AREA_H + 12
local NAV_TOTAL_W = NAV_W * 2 + NAV_GAP
local PANEL_H = NAV_Y + NAV_H + PAGE_TEXT_H + 10
local BACK_W = 150
local TAB_FONT_MAX, TAB_FONT_MIN = 22, 12
local NAME_FONT_MAX, NAME_FONT_MIN = 20, 13
local HEAD_FONT_MAX, HEAD_FONT_MIN = 18, 11
local CELL_FONT_MIN = 13
local MEASURE = {}

local COLS = {
	icon = { 12, 120 },
	name = { 145, 0 },
	class_icon = { 0, 30 },
	kills = { 0, 110 },
	divider = { 0, 2 },
	total_kills = { 0, 130 },
	winrate = { 0, 190 },
	havoc_winrate = { 0, 170 },
	damage = { 0, 150 },
	accuracy = { 0, 100 },
	details = { 1508, 114 },
}
local RIGHT_COLS = { "accuracy", "damage", "havoc_winrate", "winrate", "total_kills" }
local ROW_COLS = { "class_icon", "kills", "divider", "total_kills", "winrate", "havoc_winrate", "damage", "accuracy" }
local VALUE_COLS = { "kills", "total_kills", "winrate", "havoc_winrate", "damage", "accuracy" }
local VALUE_FONT = { kills = 22, total_kills = 20, winrate = 20, havoc_winrate = 20, damage = 20, accuracy = 20 }
local KILLS_PASSES = { "class_icon", "kills", "divider" }

local function place_columns(hide_havoc)
	local x = COLS.details[1] - 26
	for i = 1, #RIGHT_COLS do
		local key = RIGHT_COLS[i]
		if not (hide_havoc and key == "havoc_winrate") then
			local col = COLS[key]
			x = x - col[2]
			col[1] = x
			x = x - 10
		end
	end
	COLS.divider[1] = x - COLS.divider[2]
	COLS.kills[1] = COLS.divider[1] - 10 - COLS.kills[2]
	COLS.class_icon[1] = COLS.kills[1] - 8 - COLS.class_icon[2]
	COLS.name[2] = COLS.class_icon[1] - 10 - COLS.name[1]
end
place_columns(false)

local SORT_COLUMNS = { "name", "kills", "total_kills", "winrate", "havoc_winrate", "damage", "accuracy" }
local LOADING_ICON = "content/ui/materials/loading/loading_icon"
local ARROW_ICON = "content/ui/materials/buttons/arrow_01"
local ALL = mod._CLASS_ALL
local ALL_ICON = mod._CLASS_ALL_ICON

local TABS = { { name = ALL, icon = ALL_ICON } }
do
	local list = mod._class_list()
	for i = 1, #list do
		TABS[#TABS + 1] = list[i]
	end
end
local TABS_W = CONTENT_W - STRIP_PAD * 2
local TAB_W = math.floor((TABS_W - TAB_GAP * (#TABS - 1)) / #TABS)
local TAB_X = STRIP_PAD + math.floor((TABS_W - TAB_W * #TABS - TAB_GAP * (#TABS - 1)) / 2)

local function color_copy(from, to)
	to[1], to[2], to[3], to[4] = from[1], from[2], from[3], from[4]
end

local scenegraph_definition = {
	screen = UIWorkspaceSettings.screen,
	canvas = {
		horizontal_alignment = "center",
		parent = "screen",
		vertical_alignment = "center",
		size = { 1920, 1080 },
		position = { 0, 0, 0 },
	},
	panel = {
		horizontal_alignment = "left",
		parent = "canvas",
		vertical_alignment = "top",
		size = { WIDTH, PANEL_H },
		position = { SIDE, PANEL_Y, 10 },
	},
	class_strip = {
		horizontal_alignment = "left",
		parent = "panel",
		vertical_alignment = "top",
		size = { CONTENT_W, STRIP_H },
		position = { INSET, STRIP_Y, 12 },
	},
	column_header = {
		horizontal_alignment = "left",
		parent = "panel",
		vertical_alignment = "top",
		size = { CONTENT_W, COLUMN_H },
		position = { INSET, HEADER_Y, 14 },
	},
	rows_area = {
		horizontal_alignment = "left",
		parent = "panel",
		vertical_alignment = "top",
		size = { CONTENT_W, ROWS_AREA_H },
		position = { INSET, ROW_Y, 14 },
	},
	page_nav = {
		horizontal_alignment = "left",
		parent = "panel",
		vertical_alignment = "top",
		size = { NAV_TOTAL_W, NAV_H + PAGE_TEXT_H },
		position = { math.floor((WIDTH - NAV_TOTAL_W) / 2), NAV_Y, 14 },
	},
	page_prev = {
		horizontal_alignment = "left",
		parent = "page_nav",
		vertical_alignment = "top",
		size = { NAV_W, NAV_H },
		position = { 0, 0, 1 },
	},
	page_next = {
		horizontal_alignment = "left",
		parent = "page_nav",
		vertical_alignment = "top",
		size = { NAV_W, NAV_H },
		position = { NAV_W + NAV_GAP, 0, 1 },
	},
	page_text = {
		horizontal_alignment = "left",
		parent = "page_nav",
		vertical_alignment = "top",
		size = { NAV_TOTAL_W, PAGE_TEXT_H },
		position = { 0, NAV_H, 1 },
	},
}

for i = 1, #TABS do
	scenegraph_definition["tab_" .. i] = {
		horizontal_alignment = "left",
		parent = "class_strip",
		vertical_alignment = "top",
		size = { TAB_W, TAB_H },
		position = { TAB_X + (i - 1) * (TAB_W + TAB_GAP), STRIP_PAD, 4 },
	}
end
for i = 1, ROWS do
	scenegraph_definition["row_" .. i] = {
		horizontal_alignment = "left",
		parent = "panel",
		vertical_alignment = "top",
		size = { CONTENT_W, ROW_H },
		position = { INSET, ROW_Y + (i - 1) * ROW_PITCH, 14 },
	}
end

local function text_style(col, font_size, color, alignment)
	return {
		font_type = "proxima_nova_bold",
		font_size = font_size,
		text_color = color,
		text_horizontal_alignment = alignment or "left",
		text_vertical_alignment = "center",
		horizontal_alignment = "left",
		vertical_alignment = "center",
		size = { COLS[col][2] + 120, ROW_H },
		offset = { COLS[col][1], 0, 5 },
	}
end

local function class_tab_definition(scenegraph_id)
	local passes = table.clone(ButtonPassTemplates.terminal_tab_menu_button)
	for i = 1, #passes do
		local pass = passes[i]
		if pass.style_id == "background_gradient" then
			pass.visibility_function = function(content)
				return content.hotspot.is_hover or content.hotspot.is_selected
			end
		elseif pass.style_id == "frame" then
			pass.style.selected_color = Color.terminal_frame_selected(nil, true)
		elseif pass.style_id == "corner" then
			pass.style.selected_color = Color.terminal_corner_selected(nil, true)
		elseif pass.style_id == "text" then
			local style = table.clone(pass.style)
			style.text_horizontal_alignment = "left"
			style.font_size = TAB_FONT_MAX
			style.offset = { 62, 0, 4 }
			style.size = { TAB_W - 68, TAB_H }
			style.selected_color = Color.terminal_text_header_selected(255, true)
			pass.style = style
			pass.change_function = function(content, s)
				local hotspot = content.hotspot
				local from = hotspot.is_selected and s.selected_color
					or (hotspot.is_hover and s.hover_color)
					or s.default_color
				color_copy(from, s.text_color)
			end
		end
	end
	passes[#passes + 1] = {
		pass_type = "texture",
		style_id = "icon",
		value_id = "icon",
		value = ALL_ICON,
		style = {
			horizontal_alignment = "left",
			vertical_alignment = "center",
			size = { 40, 40 },
			offset = { 14, 0, 4 },
			color = Color.terminal_icon(255, true),
			default_color = Color.terminal_icon(255, true),
			selected_color = Color.terminal_icon_selected(255, true),
		},
		change_function = function(content, s)
			local hotspot = content.hotspot
			color_copy((hotspot.is_selected or hotspot.is_hover) and s.selected_color or s.default_color, s.color)
		end,
	}
	return UIWidget.create_definition(passes, scenegraph_id)
end

local function frame_passes(prefix, hotspot_id, offset, size)
	return {
		{
			pass_type = "texture",
			style_id = prefix .. "gradient",
			value = "content/ui/materials/gradients/gradient_vertical",
			style = {
				horizontal_alignment = "left",
				vertical_alignment = "center",
				scale_to_material = true,
				size = size,
				offset = { offset[1], 0, offset[3] },
				color = Color.terminal_background_gradient(255, true),
			},
			visibility_function = function(content)
				return content[hotspot_id].is_hover
			end,
		},
		{
			pass_type = "texture",
			style_id = prefix .. "frame",
			value = "content/ui/materials/frames/frame_tile_2px",
			style = {
				horizontal_alignment = "left",
				vertical_alignment = "center",
				scale_to_material = true,
				size = size,
				offset = { offset[1], 0, offset[3] + 1 },
				color = Color.terminal_frame(255, true),
				default_color = Color.terminal_frame(255, true),
				hover_color = Color.terminal_frame_hover(255, true),
			},
			change_function = function(content, s)
				color_copy(content[hotspot_id].is_hover and s.hover_color or s.default_color, s.color)
			end,
		},
		{
			pass_type = "texture",
			style_id = prefix .. "corner",
			value = "content/ui/materials/frames/frame_corner_2px",
			style = {
				horizontal_alignment = "left",
				vertical_alignment = "center",
				scale_to_material = true,
				size = size,
				offset = { offset[1], 0, offset[3] + 2 },
				color = Color.terminal_corner(255, true),
				default_color = Color.terminal_corner(255, true),
				hover_color = Color.terminal_corner_hover(255, true),
			},
			change_function = function(content, s)
				color_copy(content[hotspot_id].is_hover and s.hover_color or s.default_color, s.color)
			end,
		},
	}
end

local function row_definition(scenegraph_id)
	local passes = {
		{ content_id = "hotspot", pass_type = "hotspot", style_id = "hotspot", content = {} },
		{
			pass_type = "texture",
			style_id = "background",
			value = "content/ui/materials/backgrounds/default_square",
			style = { color = Color.terminal_background_dark(153, true), offset = { 0, 0, 0 } },
		},
		{
			pass_type = "texture",
			style_id = "icon",
			value_id = "icon",
			value = "content/ui/materials/icons/weapons/hud/debug_primary",
			style = {
				horizontal_alignment = "left",
				vertical_alignment = "center",
				size = { COLS.icon[2], ROW_H },
				offset = { COLS.icon[1], 0, 5 },
				color = Color.terminal_icon(255, true),
			},
			visibility_function = function(content)
				return content.icon ~= nil
			end,
		},
		{ pass_type = "text", style_id = "name", value_id = "name", value = "",
			style = text_style("name", NAME_FONT_MAX, Color.terminal_text_header(255, true)) },
		{
			pass_type = "texture",
			style_id = "class_icon",
			value_id = "class_icon",
			value = ALL_ICON,
			style = {
				horizontal_alignment = "left",
				vertical_alignment = "center",
				size = { COLS.class_icon[2], COLS.class_icon[2] },
				offset = { COLS.class_icon[1], 0, 5 },
				color = Color.terminal_icon(255, true),
			},
		},
		{ pass_type = "text", style_id = "kills", value_id = "kills", value = "",
			style = text_style("kills", 22, Color.terminal_text_header_selected(255, true)) },
		{
			pass_type = "texture",
			style_id = "divider",
			value = "content/ui/materials/backgrounds/default_square",
			style = {
				horizontal_alignment = "left",
				vertical_alignment = "center",
				size = { COLS.divider[2], 30 },
				offset = { COLS.divider[1], 0, 5 },
				color = Color.terminal_frame(255, true),
			},
		},
		{ pass_type = "text", style_id = "total_kills", value_id = "total_kills", value = "",
			style = text_style("total_kills", 20, Color.terminal_text_body(255, true)) },
		{ pass_type = "text", style_id = "winrate", value_id = "winrate", value = "",
			style = text_style("winrate", 20, Color.terminal_text_body(255, true)) },
		{ pass_type = "text", style_id = "havoc_winrate", value_id = "havoc_winrate", value = "",
			style = text_style("havoc_winrate", 20, Color.terminal_text_body(255, true)) },
		{ pass_type = "text", style_id = "damage", value_id = "damage", value = "",
			style = text_style("damage", 20, Color.terminal_text_body(255, true)) },
		{ pass_type = "text", style_id = "accuracy", value_id = "accuracy", value = "",
			style = text_style("accuracy", 20, Color.terminal_text_body(255, true)) },
		{
			content_id = "details_hotspot",
			pass_type = "hotspot",
			style_id = "details_hotspot",
			content = {},
			style = {
				horizontal_alignment = "left",
				vertical_alignment = "center",
				size = { COLS.details[2], 34 },
				offset = { COLS.details[1], 0, 6 },
			},
		},
	}
	local frame = frame_passes("details_", "details_hotspot", { COLS.details[1], 0, 6 }, { COLS.details[2], 34 })
	for i = 1, #frame do
		local pass = frame[i]
		local base_visibility = pass.visibility_function
		pass.visibility_function = function(content)
			return content.has_details and (not base_visibility or base_visibility(content))
		end
		passes[#passes + 1] = pass
	end
	passes[#passes + 1] = {
		pass_type = "text",
		style_id = "details_text",
		value_id = "details_text",
		value = "",
		style = {
			font_type = "proxima_nova_bold",
			font_size = 18,
			text_color = Color.terminal_text_body(255, true),
			default_color = Color.terminal_text_body(255, true),
			hover_color = Color.terminal_text_header_selected(255, true),
			text_horizontal_alignment = "center",
			text_vertical_alignment = "center",
			horizontal_alignment = "left",
			vertical_alignment = "center",
			size = { COLS.details[2], 34 },
			offset = { COLS.details[1], 0, 9 },
		},
		change_function = function(content, s)
			color_copy(content.details_hotspot.is_hover and s.hover_color or s.default_color, s.text_color)
		end,
		visibility_function = function(content)
			return content.has_details
		end,
	}
	local row_frame = frame_passes("", "hotspot", { 0, 0, 1 }, { CONTENT_W, ROW_H })
	for i = 1, #row_frame do
		passes[#passes + 1] = row_frame[i]
	end
	return UIWidget.create_definition(passes, scenegraph_id)
end

local function column_header_definition()
	local passes = {
		{
			pass_type = "texture",
			style_id = "class_icon",
			value_id = "class_icon",
			value = ALL_ICON,
			style = {
				horizontal_alignment = "left",
				vertical_alignment = "center",
				size = { 26, 26 },
				offset = { COLS.class_icon[1] + 2, 0, 5 },
				color = Color.terminal_text_body_sub_header(255, true),
			},
		},
		{
			pass_type = "texture",
			style_id = "underline",
			value = "content/ui/materials/backgrounds/default_square",
			style = {
				horizontal_alignment = "left",
				vertical_alignment = "bottom",
				size = { CONTENT_W, 2 },
				offset = { 0, 0, 4 },
				color = Color.terminal_frame(255, true),
			},
		},
	}
	for i = 1, #SORT_COLUMNS do
		local key = SORT_COLUMNS[i]
		local col = COLS[key]
		local x = col[1]
		local hotspot_id = "h_" .. key
		passes[#passes + 1] = {
			content_id = hotspot_id,
			pass_type = "hotspot",
			style_id = hotspot_id,
			content = {},
			style = {
				horizontal_alignment = "left",
				vertical_alignment = "center",
				size = { col[2], COLUMN_H },
				offset = { x, 0, 6 },
			},
		}
		passes[#passes + 1] = {
			pass_type = "text",
			style_id = "t_" .. key,
			value_id = "t_" .. key,
			value = "",
			style = {
				font_type = "proxima_nova_bold",
				font_size = 18,
				text_color = Color.terminal_text_body_sub_header(255, true),
				default_color = Color.terminal_text_body_sub_header(255, true),
				hover_color = Color.terminal_text_header(255, true),
				selected_color = Color.terminal_text_header_selected(255, true),
				text_horizontal_alignment = "left",
				text_vertical_alignment = "center",
				horizontal_alignment = "left",
				vertical_alignment = "center",
				size = { col[2] + 8, COLUMN_H },
				offset = { x, 0, 7 },
			},
			change_function = function(content, s)
				local from = content.sort_key == key and s.selected_color
					or (content[hotspot_id].is_hover and s.hover_color)
					or s.default_color
				color_copy(from, s.text_color)
			end,
		}
	end
	return UIWidget.create_definition(passes, "column_header")
end

local function nav_button_definition(scenegraph_id, flip)
	return UIWidget.create_definition({
		{ content_id = "hotspot", pass_type = "hotspot", style_id = "hotspot", content = {} },
		{
			pass_type = "texture",
			style_id = "background",
			value = "content/ui/materials/backgrounds/default_square",
			style = { color = Color.terminal_background_dark(153, true), offset = { 0, 0, 0 } },
		},
		{
			pass_type = "texture",
			style_id = "gradient",
			value = "content/ui/materials/gradients/gradient_vertical",
			style = {
				scale_to_material = true,
				color = Color.terminal_background_gradient(255, true),
				offset = { 0, 0, 1 },
			},
			visibility_function = function(content)
				return content.hotspot.is_hover and not content.hotspot.disabled
			end,
		},
		{
			pass_type = "texture",
			style_id = "frame",
			value = "content/ui/materials/frames/frame_tile_2px",
			style = {
				scale_to_material = true,
				color = Color.terminal_frame(255, true),
				default_color = Color.terminal_frame(255, true),
				hover_color = Color.terminal_frame_hover(255, true),
				offset = { 0, 0, 2 },
			},
			change_function = function(content, s)
				local hotspot = content.hotspot
				color_copy(hotspot.is_hover and not hotspot.disabled and s.hover_color or s.default_color, s.color)
			end,
		},
		{
			pass_type = "texture",
			style_id = "corner",
			value = "content/ui/materials/frames/frame_corner_2px",
			style = {
				scale_to_material = true,
				color = Color.terminal_corner(255, true),
				default_color = Color.terminal_corner(255, true),
				hover_color = Color.terminal_corner_hover(255, true),
				offset = { 0, 0, 3 },
			},
			change_function = function(content, s)
				local hotspot = content.hotspot
				color_copy(hotspot.is_hover and not hotspot.disabled and s.hover_color or s.default_color, s.color)
			end,
		},
		{
			pass_type = "texture_uv",
			style_id = "arrow",
			value = ARROW_ICON,
			style = {
				horizontal_alignment = "center",
				vertical_alignment = "center",
				size = { 20, 30 },
				offset = { 0, 0, 4 },
				color = Color.terminal_text_header(255, true),
				default_color = Color.terminal_text_header(255, true),
				hover_color = Color.terminal_text_header_selected(255, true),
				disabled_color = Color.terminal_text_body_sub_header(90, true),
				uvs = flip and { { 1, 0 }, { 0, 1 } } or { { 0, 0 }, { 1, 1 } },
			},
			change_function = function(content, s)
				local hotspot = content.hotspot
				local from = hotspot.disabled and s.disabled_color
					or (hotspot.is_hover and s.hover_color)
					or s.default_color
				color_copy(from, s.color)
			end,
		},
	}, scenegraph_id)
end

local function detail_header_definition()
	local passes = {
		{
			content_id = "back_hotspot",
			pass_type = "hotspot",
			style_id = "back_hotspot",
			content = {},
			style = {
				horizontal_alignment = "left",
				vertical_alignment = "center",
				size = { BACK_W, HEADER_H },
				offset = { 0, 0, 6 },
			},
		},
	}
	local frame = frame_passes("back_", "back_hotspot", { 0, 0, 6 }, { BACK_W, HEADER_H })
	for i = 1, #frame do
		passes[#passes + 1] = frame[i]
	end
	passes[#passes + 1] = {
		pass_type = "text",
		style_id = "back_text",
		value_id = "back_text",
		value = "",
		style = {
			font_type = "proxima_nova_bold",
			font_size = 18,
			text_color = Color.terminal_text_body(255, true),
			default_color = Color.terminal_text_body(255, true),
			hover_color = Color.terminal_text_header_selected(255, true),
			text_horizontal_alignment = "center",
			text_vertical_alignment = "center",
			horizontal_alignment = "left",
			vertical_alignment = "center",
			size = { BACK_W, HEADER_H },
			offset = { 0, 0, 9 },
		},
		change_function = function(content, s)
			color_copy(content.back_hotspot.is_hover and s.hover_color or s.default_color, s.text_color)
		end,
	}
	passes[#passes + 1] = {
		pass_type = "texture",
		style_id = "icon",
		value_id = "icon",
		value = "content/ui/materials/icons/weapons/hud/debug_primary",
		style = {
			horizontal_alignment = "left",
			vertical_alignment = "center",
			size = { 100, HEADER_H },
			offset = { BACK_W + 24, 0, 5 },
			color = Color.terminal_icon(255, true),
		},
		visibility_function = function(content)
			return content.icon ~= nil
		end,
	}
	passes[#passes + 1] = {
		pass_type = "text",
		style_id = "name",
		value_id = "name",
		value = "",
		style = {
			font_type = "proxima_nova_bold",
			font_size = 22,
			text_color = Color.terminal_text_header(255, true),
			text_horizontal_alignment = "left",
			text_vertical_alignment = "center",
			horizontal_alignment = "left",
			vertical_alignment = "center",
			size = { CONTENT_W - BACK_W - 150, HEADER_H },
			offset = { BACK_W + 140, 0, 5 },
		},
	}
	passes[#passes + 1] = {
		pass_type = "texture",
		style_id = "underline",
		value = "content/ui/materials/backgrounds/default_square",
		style = {
			horizontal_alignment = "left",
			vertical_alignment = "bottom",
			size = { CONTENT_W, 2 },
			offset = { 0, 4, 4 },
			color = Color.terminal_frame(255, true),
		},
	}
	return UIWidget.create_definition(passes, "column_header")
end

local widget_definitions = {
	panel = UIWidget.create_definition({
		{
			pass_type = "texture",
			style_id = "background",
			value = "content/ui/materials/backgrounds/terminal_basic",
			style = {
				scale_to_material = true,
				color = Color.terminal_grid_background(255, true),
				offset = { 0, 0, 0 },
			},
		},
	}, "panel"),
	class_strip = UIWidget.create_definition({
		{
			pass_type = "texture",
			style_id = "background",
			value = "content/ui/materials/backgrounds/default_square",
			style = { color = Color.terminal_background_dark(153, true), offset = { 0, 0, 0 } },
		},
		{
			pass_type = "texture",
			style_id = "frame",
			value = "content/ui/materials/frames/frame_tile_2px",
			style = { scale_to_material = true, color = Color.terminal_frame(255, true), offset = { 0, 0, 1 } },
		},
		{
			pass_type = "texture",
			style_id = "corner",
			value = "content/ui/materials/frames/frame_corner_2px",
			style = { scale_to_material = true, color = Color.terminal_corner(255, true), offset = { 0, 0, 2 } },
		},
	}, "class_strip"),
	column_header = column_header_definition(),
	detail_header = detail_header_definition(),
	status = UIWidget.create_definition({
		{
			pass_type = "texture",
			style_id = "loading",
			value = LOADING_ICON,
			style = {
				horizontal_alignment = "center",
				vertical_alignment = "center",
				size = { 160, 160 },
				color = { 255, 255, 255, 255 },
				offset = { 0, -10, 5 },
			},
			visibility_function = function(content)
				return content.loading
			end,
		},
		{
			pass_type = "text",
			style_id = "text",
			value_id = "text",
			value = "",
			style = {
				font_type = "proxima_nova_bold",
				font_size = 22,
				text_color = Color.terminal_text_body_sub_header(255, true),
				text_horizontal_alignment = "center",
				text_vertical_alignment = "center",
				offset = { 0, 0, 5 },
			},
			visibility_function = function(content)
				return not content.loading
			end,
		},
	}, "rows_area"),
	page_prev = nav_button_definition("page_prev", true),
	page_next = nav_button_definition("page_next", false),
	page_text = UIWidget.create_definition({
		{
			pass_type = "text",
			style_id = "text",
			value_id = "text",
			value = "",
			style = {
				font_type = "proxima_nova_bold",
				font_size = 20,
				text_color = Color.terminal_text_body(255, true),
				text_horizontal_alignment = "center",
				text_vertical_alignment = "center",
				offset = { 0, 2, 5 },
			},
		},
	}, "page_text"),
}

for i = 1, #TABS do
	widget_definitions["tab_" .. i] = class_tab_definition("tab_" .. i)
end
for i = 1, ROWS do
	widget_definitions["row_" .. i] = row_definition("row_" .. i)
end

local definitions = {
	scenegraph_definition = scenegraph_definition,
	widget_definitions = widget_definitions,
}

local WeaponKillCounterClassView = class("WeaponKillCounterClassView", "BaseView")

WeaponKillCounterClassView.init = function(self, settings, context)
	self._class_context = context or {}
	WeaponKillCounterClassView.super.init(self, definitions, settings, context)
	self._pass_input = true
	self._pass_draw = true
	self._sort_key = "kills"
	self._sort_descending = true
	self._page = 0
	self._detail = nil
end

local function viewed_player(context)
	local player = context.player
	if type(player) == "table" and type(player.account_id) == "function" then
		return player
	end
	return nil
end

local function archetype_of(player)
	local profile = type(player.profile) == "function" and player:profile()
	local archetype = type(profile) == "table" and profile.archetype
	return type(archetype) == "table" and archetype.name or nil
end

local function has_tab(class)
	for i = 1, #TABS do
		if TABS[i].name == class then return true end
	end
	return false
end

WeaponKillCounterClassView.on_enter = function(self)
	WeaponKillCounterClassView.super.on_enter(self)
	local context = self._class_context
	local parent = context.parent
	self._is_own = not (parent and parent._is_own_player == false)
	self._player = viewed_player(context)
	self._class = ALL
	self._owned = nil
	if not self._is_own and self._player then
		mod._sync_focus(self._player)
		local archetype = archetype_of(self._player)
		if has_tab(archetype) then
			self._class = archetype
		end
	end
	local widgets = self._widgets_by_name
	local all_text = Utf8.upper(mod:localize("wkc_class_all"))
	for i = 1, #TABS do
		local tab = TABS[i]
		local widget = widgets["tab_" .. i]
		widget.content.text = tab.name == ALL and all_text or Localize(tab.loc)
		widget.content.icon = tab.icon
		self:_fit_tab_text(widget)
	end
	local details = Utf8.upper(Localize("loc_character_create_button_details"))
	for i = 1, ROWS do
		local row = widgets["row_" .. i]
		row.content.details_text = details
		self:_fit_text(details, row.style.details_text, COLS.details[2] - 8, 18, 11, 2)
	end
	local back = Utf8.upper(Localize("loc_view_back"))
	widgets.detail_header.content.back_text = back
	self:_fit_text(back, widgets.detail_header.style.back_text, BACK_W - 12, 18, 11, 2)
	widgets.detail_header.visible = false
	self:_place_columns()
	self:_setup_background_world()
	if self._is_own then
		mod._class_fetch_owners()
	end
	self:_layout_tabs()
	self:_refresh(true)
end

WeaponKillCounterClassView._place_columns = function(self)
	local hide_havoc = mod:get("wkc_hide_havoc") == true
	self._hide_havoc = hide_havoc
	place_columns(hide_havoc)
	local widgets = self._widgets_by_name
	for i = 1, ROWS do
		local style = widgets["row_" .. i].style
		for j = 1, #ROW_COLS do
			local key = ROW_COLS[j]
			style[key].offset[1] = COLS[key][1]
		end
		style.name.size[1] = COLS.name[2]
		for j = 1, #VALUE_COLS do
			local key = VALUE_COLS[j]
			style[key].size[1] = COLS[key][2] + 8
		end
		style.havoc_winrate.visible = not hide_havoc
	end
	local header = widgets.column_header.style
	header.class_icon.offset[1] = COLS.class_icon[1] + 2
	for i = 1, #SORT_COLUMNS do
		local key = SORT_COLUMNS[i]
		local col = COLS[key]
		local hotspot, text = header["h_" .. key], header["t_" .. key]
		hotspot.offset[1] = key == "kills" and COLS.class_icon[1] or col[1]
		hotspot.size[1] = col[2] + (key == "kills" and col[1] - COLS.class_icon[1] or 0)
		text.offset[1] = col[1]
		text.size[1] = col[2] + 8
	end
	header.h_havoc_winrate.visible = not hide_havoc
	header.t_havoc_winrate.visible = not hide_havoc
end

WeaponKillCounterClassView._layout_tabs = function(self)
	local owned = self._owned
	local widgets = self._widgets_by_name
	local shown = 0
	for i = 1, #TABS do
		local name = TABS[i].name
		local visible = name == ALL or owned == nil or owned[name] == true
		widgets["tab_" .. i].visible = visible
		if visible then shown = shown + 1 end
	end
	local x = STRIP_PAD + math.floor((TABS_W - TAB_W * shown - TAB_GAP * (shown - 1)) / 2)
	for i = 1, #TABS do
		if widgets["tab_" .. i].visible then
			self:_set_scenegraph_position("tab_" .. i, x)
			x = x + TAB_W + TAB_GAP
		end
	end
	if owned and self._class ~= ALL and not owned[self._class] then
		self._class = ALL
		self._page = 0
	end
end

WeaponKillCounterClassView._setup_background_world = function(self)
	local bg = mod._class_background()
	self._background = bg
	self:_register_event(bg.camera_event, "_wkc_register_camera")
	self._world_spawner = UIWorldSpawner:new("wkc_class_world", 1, "ui", self.view_name)
	self._world_spawner:spawn_level(bg.level)
end

WeaponKillCounterClassView._wkc_register_camera = function(self, camera_unit)
	local bg = self._background
	self:_unregister_event(bg.camera_event)
	local spawner = self._world_spawner
	if not spawner then return end
	spawner:create_viewport(camera_unit, "wkc_class_viewport", "default", 1, bg.shading)
	spawner:set_listener("wkc_class_viewport")
end

WeaponKillCounterClassView._fit_text = function(self, text, style, width, max_size, min_size, max_lines)
	local scale = RESOLUTION_LOOKUP.scale
	MEASURE.font_type = style.font_type
	for size = max_size, min_size, -1 do
		MEASURE.font_size = size
		local lines = UIRenderer.word_wrap(self._ui_renderer, text, style.font_type, size, width)
		local fits = #lines <= max_lines
		for i = 1, #lines do
			if fits and self:_text_size(lines[i], MEASURE) / scale > width then
				fits = false
			end
		end
		if fits then
			style.font_size = size
			return true
		end
	end
	style.font_size = min_size
	return false
end

WeaponKillCounterClassView._fit_tab_text = function(self, widget)
	self:_fit_text(widget.content.text, widget.style.text, TAB_W - 72, TAB_FONT_MAX, TAB_FONT_MIN, 2)
end

WeaponKillCounterClassView._source = function(self)
	if self._is_own then
		if mod._class_owner_state() == "loading" then
			return "loading"
		end
		return "ready", mod._class_own_rows(), nil, mod._class_owned()
	end
	if mod._class_share_rows then
		return mod._class_share_rows(self._player)
	end
	return "unavailable"
end

WeaponKillCounterClassView._refresh = function(self, force)
	local a = mod._class_rev or 0
	local b = mod._stats and mod._stats.save_counter or 0
	local c = mod._sync_rev or 0
	if not force and a == self._rev_a and b == self._rev_b and c == self._rev_c then return end
	self._rev_a, self._rev_b, self._rev_c = a, b, c
	local state, rows_by_class, ready, owned = self:_source()
	if owned ~= self._owned then
		self._owned = owned
		self:_layout_tabs()
	end
	self._state = state
	self._rows_by_class = rows_by_class or {}
	self._ready = ready
	if self._detail then
		self:_apply_detail()
	else
		self:_apply()
	end
end

local function tab_icon(class)
	for i = 1, #TABS do
		if TABS[i].name == class then return TABS[i].icon end
	end
	return ALL_ICON
end

WeaponKillCounterClassView._set_nav = function(self, visible, page, pages)
	local widgets = self._widgets_by_name
	local prev, nxt, text = widgets.page_prev, widgets.page_next, widgets.page_text
	prev.visible, nxt.visible, text.visible = visible, visible, visible
	prev.content.hotspot.disabled = page <= 0
	nxt.content.hotspot.disabled = page >= pages - 1
	text.content.text = (page + 1) .. " / " .. pages
	self._pages = visible and pages or 1
end

WeaponKillCounterClassView._show_mode = function(self, detail)
	local widgets = self._widgets_by_name
	widgets.column_header.visible = not detail
	widgets.detail_header.visible = detail
	for i = 1, ROWS do
		widgets["row_" .. i].visible = false
	end
end

WeaponKillCounterClassView._apply = function(self)
	local widgets = self._widgets_by_name
	local class = self._class
	local icon = tab_icon(class)
	self:_show_mode(false)
	for i = 1, #TABS do
		widgets["tab_" .. i].content.hotspot.is_selected = TABS[i].name == class
	end
	local show_kills = class ~= ALL
	local sort_key = self._sort_key
	if not show_kills and sort_key == "kills" then
		sort_key = "total_kills"
	end
	local header_widget = widgets.column_header
	local header = header_widget.content
	local header_style = header_widget.style
	header.class_icon = icon
	header.sort_key = sort_key
	header_style.class_icon.visible = show_kills
	header_style.h_kills.visible = show_kills
	header_style.t_kills.visible = show_kills
	local labels = {
		name = Localize("loc_achievement_category_weapons_label"),
		kills = mod:localize("wkc_class_kills"),
		total_kills = mod:localize("wkc_class_total_kills"),
		winrate = mod:localize("wkc_row_winrate"),
		havoc_winrate = mod:localize("wkc_class_havoc_wr"),
		damage = mod:localize("wkc_class_damage"),
		accuracy = mod:localize("wkc_class_accuracy"),
	}
	for i = 1, #SORT_COLUMNS do
		local key = SORT_COLUMNS[i]
		local label = Utf8.upper(labels[key])
		if key == sort_key then
			label = label .. (self._sort_descending and " \u{25BC}" or " \u{25B2}")
		end
		header["t_" .. key] = label
		self:_fit_header(label, header_style["t_" .. key])
	end

	local ready = self._ready
	local has_rows = self._state == "ready"
	local rows = has_rows and self._rows_by_class[class] or {}
	mod._class_sort_rows(rows, self._sort_key, self._sort_descending)
	self._rows = rows
	local count, exact = #rows, #rows
	if has_rows and type(ready) == "table" then
		count = math.max(ready.counts[class] or 0, #rows)
		exact = (sort_key == "kills" or not show_kills and sort_key == "total_kills") and self._sort_descending and (ready.exact[class] or 0) or 0
	end
	local pages = math.max(1, math.ceil(count / ROWS))
	self._page = math.max(0, math.min(self._page, pages - 1))
	local first = self._page * ROWS
	local page_ready = has_rows and exact >= math.min(first + ROWS, count)

	local status = widgets.status.content
	status.loading = self._state == "loading" or (has_rows and not page_ready)
	if self._state == "unavailable" then
		status.text = mod:localize("wkc_class_unshared")
	elseif page_ready and count == 0 then
		status.text = mod:localize("wkc_class_empty")
	else
		status.text = ""
	end
	for i = 1, ROWS do
		local widget = widgets["row_" .. i]
		local r = page_ready and rows[first + i]
		for j = 1, #KILLS_PASSES do
			widget.style[KILLS_PASSES[j]].visible = show_kills
		end
		if r then
			local content = widget.content
			local kills, total_kills, winrate, damage, accuracy, havoc_winrate = mod._class_row_texts(r)
			widget.visible = true
			content.row = r
			content.icon = mod._class_icon(r.icon)
			content.name = self:_fit_name(r.label, widget.style.name)
			content.class_icon = icon
			content.kills = kills
			content.total_kills = total_kills
			content.winrate = winrate
			content.havoc_winrate = havoc_winrate
			content.damage = damage
			content.accuracy = accuracy
			self:_fit_cells(widget)
			content.has_details = not self._is_own or r.slot ~= nil
			content.details_hotspot.disabled = not content.has_details
		else
			widget.content.row = nil
		end
	end
	self:_set_nav(has_rows and count > 0, self._page, pages)
end

WeaponKillCounterClassView._open_peer_screen = function(self, r, bucket)
	mod._open_peer_weapon_details(self._class_context.parent, r, bucket, mod._base_item(r.template))
end

WeaponKillCounterClassView._apply_detail = function(self)
	local r = self._detail
	local widgets = self._widgets_by_name
	local state, bucket = mod._sync_details(self._player, r.template)
	if state == "ready" then
		self._detail = nil
		self:_apply()
		self:_open_peer_screen(r, bucket)
		return
	end
	self:_show_mode(true)
	local dh = widgets.detail_header.content
	dh.icon = mod._class_icon(r.icon)
	local title_style = widgets.detail_header.style.name
	if self:_fit_text(r.label, title_style, title_style.size[1], 22, 14, 1) then
		dh.name = r.label
	else
		dh.name = mod._fit_title_text(self, r.label, title_style.size[1], title_style.font_type, 14)
	end
	local status = widgets.status.content
	status.loading = state == "loading"
	status.text = state == "unavailable" and mod:localize("wkc_class_unshared") or ""
	self:_set_nav(false, 0, 1)
end

WeaponKillCounterClassView._open_detail = function(self, row)
	self._detail = row
	self:_apply_detail()
end

WeaponKillCounterClassView._close_detail = function(self)
	self._detail = nil
	self:_apply()
end

WeaponKillCounterClassView._fit_name = function(self, text, style)
	if self:_fit_text(text, style, COLS.name[2], NAME_FONT_MAX, NAME_FONT_MIN, 2) then
		return text
	end
	return mod._fit_title_text(self, text, COLS.name[2], style.font_type, NAME_FONT_MIN)
end

WeaponKillCounterClassView._fit_header = function(self, text, style)
	self:_fit_text(text, style, style.size[1], HEAD_FONT_MAX, HEAD_FONT_MIN, 2)
end

WeaponKillCounterClassView._fit_cells = function(self, widget)
	local content, style = widget.content, widget.style
	for i = 1, #VALUE_COLS do
		local key = VALUE_COLS[i]
		local s = style[key]
		self:_fit_text(content[key], s, s.size[1], VALUE_FONT[key], CELL_FONT_MIN, 1)
	end
end

WeaponKillCounterClassView._select_class = function(self, class)
	if class == self._class and not self._detail then return end
	self._detail = nil
	self._class = class
	self._page = 0
	self:_apply()
end

WeaponKillCounterClassView._sort_by = function(self, key)
	if key == self._sort_key then
		self._sort_descending = not self._sort_descending
	else
		self._sort_key = key
		self._sort_descending = key ~= "name"
	end
	self._page = 0
	self:_apply()
end

WeaponKillCounterClassView._flip = function(self, dir)
	if self._detail then return end
	local page = math.max(0, math.min(self._page + dir, (self._pages or 1) - 1))
	if page == self._page then return end
	self._page = page
	self:_apply()
end

WeaponKillCounterClassView.update = function(self, dt, t, input_service)
	if self._world_spawner then
		self._world_spawner:update(dt, t)
	end
	self:_refresh(false)
	local widgets = self._widgets_by_name
	for i = 1, #TABS do
		local hotspot = widgets["tab_" .. i].content.hotspot
		if hotspot.on_pressed then
			hotspot.on_pressed = nil
			self:_select_class(TABS[i].name)
		end
	end
	local header = widgets.column_header.content
	for i = 1, #SORT_COLUMNS do
		local key = SORT_COLUMNS[i]
		local hotspot = header["h_" .. key]
		if hotspot and hotspot.on_pressed then
			hotspot.on_pressed = nil
			if key == "total_kills" and self._class == ALL and self._sort_key == "kills" then
				key = "kills"
			end
			self:_sort_by(key)
		end
	end
	for i = 1, ROWS do
		local content = widgets["row_" .. i].content
		local hotspot = content.details_hotspot
		if hotspot and hotspot.on_pressed then
			hotspot.on_pressed = nil
			if content.row and content.has_details then
				if self._is_own then
					mod._open_weapon_details(self._class_context.parent, content.row)
				else
					self:_open_detail(content.row)
				end
			end
		end
	end
	local back = widgets.detail_header.content.back_hotspot
	if back and back.on_pressed then
		back.on_pressed = nil
		if self._detail then self:_close_detail() end
	end
	local prev = widgets.page_prev.content.hotspot
	if prev.on_pressed then
		prev.on_pressed = nil
		self:_flip(-1)
	end
	local nxt = widgets.page_next.content.hotspot
	if nxt.on_pressed then
		nxt.on_pressed = nil
		self:_flip(1)
	end
	if input_service and (self._pages or 1) > 1 then
		local axis = input_service:get("scroll_axis")
		local dy = axis and axis[2] or 0
		if dy ~= 0 then
			self:_flip(dy > 0 and -1 or 1)
		end
	end
	return WeaponKillCounterClassView.super.update(self, dt, t, input_service)
end

WeaponKillCounterClassView.on_exit = function(self)
	local spawner = self._world_spawner
	if spawner then
		spawner:release_listener()
		spawner:destroy()
		self._world_spawner = nil
	end
	WeaponKillCounterClassView.super.on_exit(self)
end

return WeaponKillCounterClassView
