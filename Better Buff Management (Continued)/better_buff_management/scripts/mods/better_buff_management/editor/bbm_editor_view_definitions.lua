local UIWidget = require("scripts/managers/ui/ui_widget")
local ButtonPassTemplates = require("scripts/ui/pass_templates/button_pass_templates")
local TextInputPassTemplates = require("scripts/ui/pass_templates/text_input_pass_templates")

-- Keep BAR_ROWS / CLASS_BTNS / BAR_COLS.. / CAT_COLS.. / PK_ROWS / GHOSTS.. in sync with bbm_editor_view.lua.
local PANEL_W, PANEL_H = 1760, 920
local BAR_ROWS, CLASS_BTNS, PK_ROWS = 10, 8, 10
local GHOSTS, GHOST_ICONS = 12, 6
local BAR_COLS, BAR_GRID_ROWS, BAR_ICON, BAR_STEP = 8, 3, 60, 68
local CAT_COLS, CAT_GRID_ROWS, CAT_ICON, CAT_STEP = 10, 6, 64, 72

-- Column spans (root-centre relative x): left -860..-500, middle -470..90, right 110..870.
local LX, LW = -680, 360
local ML = -470 -- middle column left edge
local CTRL = -320 -- middle column control left edge (labels sit in ML..CTRL)
local RL, RW = 110, 760

local scenegraph_definition = {
	screen = { scale = "fit", size = { 1920, 1080 }, position = { 0, 0, 0 } },
	root = {
		parent = "screen", horizontal_alignment = "center", vertical_alignment = "center",
		size = { PANEL_W, PANEL_H }, position = { 0, 0, 1 },
	},
}

local function node(id, x, y, w, h, z)
	scenegraph_definition[id] = {
		parent = "root", horizontal_alignment = "center", vertical_alignment = "center",
		size = { w, h }, position = { x, y, z or 2 },
	}
end

local widget_definitions = {}

widget_definitions.background = UIWidget.create_definition({
	{ pass_type = "rect", style = { color = { 240, 8, 10, 14 } } },
	{ pass_type = "texture", value = "content/ui/materials/frames/frame_tile_2px",
		style = { color = { 255, 120, 100, 70 }, scale_to_material = true } },
}, "root", nil, { PANEL_W, PANEL_H })

local function text_widget(id, x, y, w, h, size, align, color)
	node(id, x, y, w, h, 3)
	return UIWidget.create_definition({
		{ pass_type = "text", value_id = "text", style_id = "text", value = "",
			style = { font_type = "proxima_nova_bold", font_size = size or 22,
				text_horizontal_alignment = align or "center", text_vertical_alignment = "center",
				text_color = color or { 255, 235, 235, 235 }, drop_shadow = true, offset = { 0, 0, 4 } } },
	}, id, { text = "" }, { w, h })
end

local function button_widget(id, x, y, w, h, font_size)
	node(id, x, y, w, h, 3)
	return UIWidget.create_definition(ButtonPassTemplates.terminal_button, id, { original_text = "" },
		{ w, h }, font_size and { text = { font_size = font_size } } or nil)
end

-- Left edge + width -> centre x (the layout below is easier to read in edges).
local function cx(left, w)
	return left + w / 2
end

local function input_widget(id, x, y, w, h, max_length)
	node(id, x, y, w, h, 3)
	return UIWidget.create_definition(TextInputPassTemplates.simple_input_field, id,
		{ input_text = "", placeholder_text = "", max_length = max_length }, { w, h })
end

-- Buff icon cell: hotspot + backdrop + vanilla buff container material (icon set per refresh via
-- material_values.talent_icon, as HudElementPlayerBuffs does) + a frame whose colour the view
-- sets in content.frame_color; hover overrides it here, per draw, so hover needs no refresh.
local COL_FRAME_HOVER = { 255, 255, 255, 255 }

local function icon_widget(id, x, y, size)
	node(id, x, y, size, size, 3)
	return UIWidget.create_definition({
		{ pass_type = "hotspot", content_id = "hotspot" },
		{ pass_type = "rect", style_id = "bg", style = { color = { 220, 20, 22, 26 } } },
		{ pass_type = "texture", style_id = "icon",
			value = "content/ui/materials/icons/buffs/hud/buff_container_with_background",
			style = { horizontal_alignment = "center", vertical_alignment = "center",
				size = { size - 8, size - 8 }, offset = { 0, 0, 1 },
				color = { 255, 255, 255, 255 },
				material_values = { opacity = 1, progress = 1 } } },
		{ pass_type = "texture", style_id = "frame", value = "content/ui/materials/frames/frame_tile_2px",
			style = { color = { 255, 60, 60, 60 }, scale_to_material = true, offset = { 0, 0, 2 } },
			change_function = function (content, style)
				style.color = content.hotspot.is_hover and COL_FRAME_HOVER or content.frame_color or style.color
			end },
	}, id, { hotspot = {}, frame_color = nil })
end

local GREY = { 255, 170, 170, 170 }

-- ===== Header =====
widget_definitions.title     = text_widget("title", 0, -420, PANEL_W - 200, 40, 28, "center")
widget_definitions.btn_close = button_widget("btn_close", PANEL_W / 2 - 34, -420, 46, 46)

-- ===== Left column: bars + global settings =====
widget_definitions.bars_label = text_widget("bars_label", LX, -370, LW, 30, 22, "left")
for r = 1, BAR_ROWS do
	widget_definitions["bar_" .. r] = button_widget("bar_" .. r, LX, -330 + (r - 1) * 44, LW, 40, 18)
end
widget_definitions.bar_prev       = button_widget("bar_prev", LX - 150, 112, 56, 40, 22)
widget_definitions.bar_page_label = text_widget("bar_page_label", LX, 112, 200, 40, 18, "center")
widget_definitions.bar_next       = button_widget("bar_next", LX + 150, 112, 56, 40, 22)
widget_definitions.btn_new_bar    = button_widget("btn_new_bar", LX, 160, LW, 40, 18)

widget_definitions.settings_label = text_widget("settings_label", LX, 208, LW, 30, 22, "left")
for i = 1, 3 do
	local y = 248 + (i - 1) * 44
	widget_definitions["opt_" .. i .. "_label"] = text_widget("opt_" .. i .. "_label", cx(-860, 250), y, 250, 40, 17, "left")
	widget_definitions["opt_" .. i .. "_btn"] = button_widget("opt_" .. i .. "_btn", cx(-600, 100), y, 100, 40, 17)
end
widget_definitions.btn_reindex = button_widget("btn_reindex", cx(-860, 176), 384, 176, 40, 16)
widget_definitions.btn_reset   = button_widget("btn_reset", cx(-676, 176), 384, 176, 40, 16)

-- ===== Middle column: selected bar =====
-- Only shown when there are no bars (the name field already shows the selected bar's name).
widget_definitions.hdr_bar = text_widget("hdr_bar", cx(ML, 560), -370, 560, 34, 24, "left")

local function label(id, y)
	widget_definitions[id] = text_widget(id, cx(ML, 146), y, 146, 40, 18, "left")
end

label("name_label", -370)
widget_definitions.name_input = input_widget("name_input", cx(CTRL, 290), -370, 290, 40, 40)
widget_definitions.btn_rename = button_widget("btn_rename", cx(-24, 114), -370, 114, 40, 17)

-- Steppers: [-big2][-big][-small] value [+small][+big][+big2]; unused buttons are hidden.
local STEP_PARTS = { "d3", "d2", "d1", "i1", "i2", "i3" }
local STEP_LEFTS = { CTRL, CTRL + 54, CTRL + 108, CTRL + 248, CTRL + 302, CTRL + 356 }
-- Position is edited in preview mode (drag + Snap), so the main page has no position rows.
local function stepper_widgets(p, y, parts, lefts, val_left)
	for k = 1, #parts do
		widget_definitions[p .. "_" .. parts[k]] = button_widget(p .. "_" .. parts[k], cx(lefts[k], 50), y, 50, 40, 15)
	end
	widget_definitions[p .. "_val"] = text_widget(p .. "_val", cx(val_left, 82), y, 82, 40, 19, "center")
end
-- Opacity-style: [-25][-10][-1] value [+1][+10][+25].
for p, y in pairs({ op = -222, ft = -126, fo = -78 }) do
	stepper_widgets(p, y, STEP_PARTS, STEP_LEFTS, CTRL + 162)
end
-- Small [-] value [+] steppers for the fade times.
stepper_widgets("fi", -30, { "d1", "i1" }, { CTRL, CTRL + 140 }, CTRL + 54)
stepper_widgets("fx", -30, { "d1", "i1" }, { CTRL + 220, CTRL + 360 }, CTRL + 274)

label("dir_label", -320)
widget_definitions.dir_btn = button_widget("dir_btn", cx(CTRL, 196), -320, 196, 40, 17)
widget_definitions.btn_preview = button_widget("btn_preview", cx(CTRL + 204, 206), -320, 206, 40, 17)
label("ord_label", -270)
widget_definitions.ord_btn = button_widget("ord_btn", cx(CTRL, 196), -270, 196, 40, 17)
widget_definitions.ads_btn = button_widget("ads_btn", cx(CTRL + 204, 206), -270, 206, 40, 17)
label("op_label", -222)
-- Out-of-combat fade: [ON/OFF] / timeout stepper / opacity stepper / fade in + out.
label("fade_label", -174)
widget_definitions.fade_btn = button_widget("fade_btn", cx(CTRL, 158), -174, 158, 40, 17)
label("ft_label", -126)
label("fo_label", -78)
label("fio_label", -30)
widget_definitions.fi_hint = text_widget("fi_hint", cx(CTRL + 190, 30), -30, 30, 40, 16, "center", GREY)
label("cls_label", 18)
for i = 1, CLASS_BTNS do
	local col = (i - 1) % 4
	local row = math.floor((i - 1) / 4)
	widget_definitions["cls_" .. i] = button_widget("cls_" .. i, cx(CTRL + col * 104, 100), 18 + row * 44, 100, 40, 15)
end
widget_definitions.btn_clear_bar  = button_widget("btn_clear_bar", cx(ML, 270), 110, 270, 40, 17)
widget_definitions.btn_delete_bar = button_widget("btn_delete_bar", cx(ML + 280, 270), 110, 270, 40, 17)

widget_definitions.bar_buffs_label = text_widget("bar_buffs_label", cx(ML, 560), 150, 560, 30, 19, "left")
local BAR_X0 = ML + (560 - (BAR_COLS * BAR_STEP - (BAR_STEP - BAR_ICON))) / 2 + BAR_ICON / 2
for i = 1, BAR_COLS * BAR_GRID_ROWS do
	local col = (i - 1) % BAR_COLS
	local row = math.floor((i - 1) / BAR_COLS)
	widget_definitions["bicon_" .. i] = icon_widget("bicon_" .. i, BAR_X0 + col * BAR_STEP, 196 + row * BAR_STEP, BAR_ICON)
end
widget_definitions.bb_prev       = button_widget("bb_prev", cx(ML, 44), 392, 44, 40, 20)
widget_definitions.bb_page_label = text_widget("bb_page_label", cx(ML + 48, 110), 392, 110, 40, 16, "center")
widget_definitions.bb_next       = button_widget("bb_next", cx(ML + 162, 44), 392, 44, 40, 20)
widget_definitions.btn_remove_sel = button_widget("btn_remove_sel", cx(ML + 260, 300), 392, 300, 40, 17)

-- ===== Right column: catalog =====
widget_definitions.tab_recent       = button_widget("tab_recent", cx(RL, 200), -370, 200, 40, 18)
widget_definitions.tab_all          = button_widget("tab_all", cx(RL + 206, 200), -370, 200, 40, 18)
widget_definitions.btn_clear_recent = button_widget("btn_clear_recent", cx(RL + RW - 200, 200), -370, 200, 40, 17)
widget_definitions.search_input     = input_widget("search_input", cx(RL, 430), -320, 430, 40, 40)
widget_definitions.btn_clear_search = button_widget("btn_clear_search", cx(RL + 436, 110), -320, 110, 40, 17)
widget_definitions.btn_unassigned   = button_widget("btn_unassigned", cx(RL + RW - 208, 208), -320, 208, 40, 16)

-- Bare hotspot under the grid: only a hover probe for mouse-wheel scrolling.
local CAT_W = CAT_COLS * CAT_STEP - (CAT_STEP - CAT_ICON)
local CAT_H = CAT_GRID_ROWS * CAT_STEP - (CAT_STEP - CAT_ICON)
local CAT_X0 = RL + (RW - CAT_W) / 2 + CAT_ICON / 2
local CAT_Y0 = -238
node("cat_area", cx(RL, RW), CAT_Y0 - CAT_ICON / 2 + CAT_H / 2, RW, CAT_H + 8, 2)
widget_definitions.cat_area = UIWidget.create_definition({
	{ pass_type = "hotspot", content_id = "hotspot" },
}, "cat_area")
for i = 1, CAT_COLS * CAT_GRID_ROWS do
	local col = (i - 1) % CAT_COLS
	local row = math.floor((i - 1) / CAT_COLS)
	widget_definitions["cicon_" .. i] = icon_widget("cicon_" .. i, CAT_X0 + col * CAT_STEP, CAT_Y0 + row * CAT_STEP, CAT_ICON)
end
widget_definitions.cat_prev       = button_widget("cat_prev", cx(RL, 56), 190, 56, 40, 22)
widget_definitions.cat_page_label = text_widget("cat_page_label", cx(RL + 60, 200), 190, 200, 40, 18, "center")
widget_definitions.cat_next       = button_widget("cat_next", cx(RL + 264, 56), 190, 56, 40, 22)
widget_definitions.cat_count      = text_widget("cat_count", cx(RL + 330, 430), 190, 430, 40, 17, "right", GREY)
widget_definitions.btn_select_vis = button_widget("btn_select_vis", cx(RL, 374), 240, 374, 40, 17)
widget_definitions.btn_deselect   = button_widget("btn_deselect", cx(RL + 386, 374), 240, 374, 40, 17)
widget_definitions.btn_add_sel    = button_widget("btn_add_sel", cx(RL, RW), 290, RW, 44, 18)
widget_definitions.cat_note       = text_widget("cat_note", cx(RL, RW), 340, RW, 30, 17, "left", GREY)

-- ===== Footer: hover / status line =====
widget_definitions.status = text_widget("status", 0, 432, PANEL_W - 80, 30, 18, "center", { 255, 180, 180, 180 })

-- ===== Buff tooltip: one widget, shown next to the hovered icon (below the picker's z) =====
-- The view positions/sizes the node and each text's offset + height after measuring the texts.
local TT_Z, TT_W = 15, 440
local function tt_text(id, size, color)
	return { pass_type = "text", value_id = id, style_id = id, value = "",
		style = { font_type = "proxima_nova_bold", font_size = size,
			text_horizontal_alignment = "left", text_vertical_alignment = "top",
			horizontal_alignment = "left", vertical_alignment = "top",
			text_color = color, size = { TT_W - 28, size }, offset = { 14, 0, 2 } } }
end
node("tooltip", 0, 0, TT_W, 100, TT_Z)
widget_definitions.tooltip = UIWidget.create_definition({
	{ pass_type = "rect", style = { color = { 245, 10, 12, 16 } } },
	{ pass_type = "texture", value = "content/ui/materials/frames/frame_tile_2px",
		style = { color = { 255, 120, 100, 70 }, scale_to_material = true, offset = { 0, 0, 1 } } },
	tt_text("title", 22, { 255, 255, 214, 96 }),
	tt_text("subtitle", 16, { 255, 160, 160, 160 }),
	tt_text("description", 18, { 255, 225, 225, 225 }),
	tt_text("internal", 14, { 255, 120, 120, 120 }),
}, "tooltip", { visible = false, title = "", subtitle = "", description = "", internal = "" })

-- ===== Preview mode (only drawn while previewing; see BBMEditorView._draw_widgets) =====
-- Ghost bars: one pooled widget per bar, parented to the full-screen "screen" node, top-left
-- aligned, so the view positions / sizes each in screen units (see _pv_layout_slot). z 0 keeps
-- them under the toolbar.
local GH_GOLD, GH_HOVER, GH_GREY = { 255, 255, 214, 96 }, { 255, 255, 255, 255 }, { 220, 170, 170, 170 }
local function ghost_color(content)
	return content.selected and GH_GOLD or (content.hotspot.is_hover and GH_HOVER or GH_GREY)
end
local ghost_passes = {
	{ pass_type = "hotspot", content_id = "hotspot" },
	{ pass_type = "rect", style = { color = { 70, 0, 0, 0 } } },
	{ pass_type = "texture", style_id = "frame", value = "content/ui/materials/frames/frame_tile_2px",
		style = { color = GH_GREY, scale_to_material = true, offset = { 0, 0, 2 } },
		change_function = function (content, style) style.color = ghost_color(content) end },
	{ pass_type = "text", value_id = "text", style_id = "text", value = "",
		style = { font_type = "proxima_nova_bold", font_size = 16,
			text_horizontal_alignment = "left", text_vertical_alignment = "bottom",
			horizontal_alignment = "left", vertical_alignment = "top",
			size = { 400, 20 }, offset = { 0, -22, 2 }, text_color = GH_GREY, drop_shadow = true },
		change_function = function (content, style) style.text_color = ghost_color(content) end },
}
for i = 1, GHOST_ICONS do
	ghost_passes[#ghost_passes + 1] = { pass_type = "texture", style_id = "icon_" .. i,
		value = "content/ui/materials/icons/buffs/hud/buff_container_with_background",
		style = { horizontal_alignment = "left", vertical_alignment = "top", size = { 38, 38 },
			offset = { 0, 0, 1 }, color = { 255, 255, 255, 255 }, visible = false,
			material_values = { opacity = 1, progress = 1 } } }
end
for i = 1, GHOSTS do
	local id = "gh_" .. i
	scenegraph_definition[id] = {
		parent = "screen", horizontal_alignment = "left", vertical_alignment = "top",
		size = { 40, 40 }, position = { 0, 0, 0 },
	}
	widget_definitions[id] = UIWidget.create_definition(ghost_passes, id,
		{ hotspot = {}, visible = false, text = "", selected = false, n_icons = 0 })
end

-- Toolbar, top-centre. pv_bg's bare hotspot is a hover probe so a click on the toolbar never
-- grabs a ghost underneath it.
local PV_Y = -440
node("pv_bg", 0, PV_Y, 1100, 56, 5)
widget_definitions.pv_bg = UIWidget.create_definition({
	{ pass_type = "hotspot", content_id = "hotspot" },
	{ pass_type = "rect", style = { color = { 235, 8, 10, 14 } } },
	{ pass_type = "texture", value = "content/ui/materials/frames/frame_tile_2px",
		style = { color = { 255, 120, 100, 70 }, scale_to_material = true } },
}, "pv_bg", { hotspot = {} })
widget_definitions.pv_name = text_widget("pv_name", cx(-540, 300), PV_Y, 300, 40, 20, "left", { 255, 255, 214, 96 })
widget_definitions.pv_pos  = text_widget("pv_pos", cx(-230, 200), PV_Y, 200, 40, 19, "center")
widget_definitions.pv_snap = button_widget("pv_snap", cx(-20, 220), PV_Y, 220, 40, 17)
widget_definitions.pv_dir  = button_widget("pv_dir", cx(210, 200), PV_Y, 200, 40, 17)
widget_definitions.pv_done = button_widget("pv_done", cx(420, 110), PV_Y, 110, 40, 17)
for _, id in ipairs({ "pv_name", "pv_pos", "pv_snap", "pv_dir", "pv_done" }) do
	scenegraph_definition[id].position[3] = 7 -- above pv_bg
end

-- ===== Shared dropdown picker: a pooled overlay, hidden until picker_open =====
local PK_Z = 20
local PK_ROW_H, PK_ARROW_H, PK_W_MIN = 40, 30, 260

node("pk_veil", 0, 0, PANEL_W, PANEL_H, PK_Z)
node("pk_panel", 0, 0, PK_W_MIN, 100, PK_Z + 1)
widget_definitions.pk_veil = UIWidget.create_definition({
	{ pass_type = "rect", style = { color = { 150, 0, 0, 0 } } },
}, "pk_veil", { visible = false })
-- The bare hotspot is only a hover probe ("is the cursor inside the picker?") for outside-click cancel.
widget_definitions.pk_panel = UIWidget.create_definition({
	{ pass_type = "hotspot", content_id = "hotspot" },
	{ pass_type = "rect", style = { color = { 250, 12, 14, 20 } } },
	{ pass_type = "texture", value = "content/ui/materials/frames/frame_tile_2px",
		style = { color = { 255, 120, 100, 70 }, scale_to_material = true } },
}, "pk_panel", { visible = false })

local function pk_button(id, h)
	node(id, 0, 0, PK_W_MIN, h, PK_Z + 2)
	widget_definitions[id] = UIWidget.create_definition(ButtonPassTemplates.terminal_button, id,
		{ original_text = "", visible = false }, nil, { text = { font_size = 19 } })
end
for i = 1, PK_ROWS do
	pk_button("pk_row_" .. i, PK_ROW_H)
end
pk_button("pk_up", PK_ARROW_H)
pk_button("pk_down", PK_ARROW_H)

return {
	widget_definitions = widget_definitions,
	scenegraph_definition = scenegraph_definition,
}
