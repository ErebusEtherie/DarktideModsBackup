
local mod = get_mod("hud_studio")

if mod.hud_studio_editor_icons then
	return mod.hud_studio_editor_icons
end

local MaterialDeps = mod:core(mod.hud_studio_material_deps, "document/material_deps")

---@alias EditorIconDraw fun(d: Draw, x: number, y: number, z: number, w: number, h: number, color: argb_table, backing_color?: argb_table, align?: EditorIconAlign)

local EditorIcons = {}

local FONT = {
	text = mod.dl.fonts.validated("itc_novarese_medium"),

	glyph = mod.dl.fonts.validated("proxima_nova_bold"),
}

local GLYPH = mod.dl.icons.icons

---@class EditorIconSpec
---@field w number   drawn size the icon is centred by
---@field h number
---@field nudge_x number  shift after centring
---@field nudge_y number
---@field rotation? number
---@field left_nudge_x? number  extra shift only when left-aligned (on top of nudge_x)

---@alias EditorIconAlign "center" | "left"

local new_spec = function(spec)
	return spec
end

---@class EditorIconSpecTable
local SPEC = {

	add = new_spec({ w = 17, h = 17, nudge_x = -1, nudge_y = -1, left_nudge_x = 1 }),

	block_simple = new_spec({ w = 10, h = 10, nudge_x = 0, nudge_y = 0 }),
	rect_node_simple = new_spec({ w = 10, h = 10, nudge_x = 0, nudge_y = 0 }),
	progress_bar_node_simple = new_spec({ w = 16, h = 6, nudge_x = 0, nudge_y = 0 }),
	text_node_simple = new_spec({ w = 17, h = 17, nudge_x = 0, nudge_y = 0 }),

	block_slim = new_spec({ w = 8, h = 8, nudge_x = 0, nudge_y = 0 }),
	rect_node_slim = new_spec({ w = 8, h = 8, nudge_x = 0, nudge_y = 0 }),
	progress_bar_node_slim = new_spec({ w = 10, h = 4, nudge_x = 0, nudge_y = 0 }),
	text_node_slim = new_spec({ w = 14, h = 14, nudge_x = 0, nudge_y = 0 }),
	workspace = new_spec({ w = 16, h = 14, nudge_x = 0, nudge_y = 0 }),

	trash = new_spec({ w = 26, h = 21, nudge_x = 0, nudge_y = -3, left_nudge_x = -4 }),

	copy = new_spec({ w = 18, h = 19, nudge_x = 0, nudge_y = 0, left_nudge_x = 0 }),
	paste_plus = new_spec({ w = 18, h = 18, nudge_x = 0, nudge_y = -1, left_nudge_x = 0 }),
	darktide = new_spec({ w = 18, h = 18, nudge_x = 1.5, nudge_y = -1.5 }),
	library = new_spec({ w = 13, h = 13, nudge_x = 0, nudge_y = 0 }),
	collapse = new_spec({ w = 6, h = 14, nudge_x = 0, nudge_y = -1 }),
	submenu = new_spec({ w = 7, h = 7, nudge_x = 0, nudge_y = 0 }),
	folder = new_spec({ w = 11, h = 11, nudge_x = 1, nudge_y = 0 }),
	grid = new_spec({ w = 17, h = 17, nudge_x = 0, nudge_y = 0 }),
	code_editor = new_spec({ w = 18, h = 18, nudge_x = 0, nudge_y = 0 }),
	search = new_spec({ w = 18, h = 18, nudge_x = 0, nudge_y = 0 }),
	block_script = new_spec({ w = 18, h = 18, nudge_x = 0, nudge_y = 0 }),
	save = new_spec({ w = 14, h = 14, nudge_x = 0, nudge_y = 0 }),
	eye = new_spec({ w = 16, h = 16, nudge_x = 0, nudge_y = 0 }),
	eye_hidden = new_spec({ w = 17, h = 17, nudge_x = 0, nudge_y = 0 }),
	eye_visible = new_spec({ w = 23, h = 23, nudge_x = 0, nudge_y = 0 }),

	raw_names = new_spec({ w = 22, h = 22, nudge_x = 0, nudge_y = 0 }),
	restore = new_spec({ w = 22, h = 22, nudge_x = 0, nudge_y = 0 }),
	insert_plus = new_spec({ w = 8, h = 8, nudge_x = 0, nudge_y = 0 }),

	group = new_spec({ w = 13, h = 13, nudge_x = 0, nudge_y = 0 }),

	node_group = new_spec({ w = 8, h = 8, nudge_x = -1, nudge_y = 0 }),
	node_group_larger = new_spec({ w = 12, h = 12, nudge_x = 0, nudge_y = 0 }),
	node_group_flipped = new_spec({ w = 12, h = 12, nudge_x = 0, nudge_y = 0 }),
	padlock = new_spec({ w = 16, h = 16, nudge_x = 0, nudge_y = 0 }),
	glyph_board = new_spec({ w = 16, h = 16, nudge_x = 0, nudge_y = 0 }),

	section = new_spec({ w = 16, h = 16, nudge_x = 0, nudge_y = 0 }),

	drag_handle = new_spec({ w = 3, h = 16, nudge_x = 1, nudge_y = 0 }),
	info = new_spec({ w = 16, h = 16, nudge_x = 0, nudge_y = 0 }),
	help = new_spec({ w = 16, h = 16, nudge_x = 0, nudge_y = 0 }),
	import_export = new_spec({ w = 16, h = 16, nudge_x = 0, nudge_y = -1, rotation = -90 }),
}

---@param spec EditorIconSpec
---@param align? EditorIconAlign
---@return number, number
local function centre(spec, x, y, w, h, align)
	local base_x = align == "left" and (spec.left_nudge_x or 0) or math.floor((w - spec.w) / 2)
	return x + base_x + spec.nudge_x, y + math.floor((h - spec.h) / 2) + spec.nudge_y
end

---@param d Draw
---@param spec EditorIconSpec
---@param align? EditorIconAlign
local function glyph(d, text, size, spec, x, y, z, w, h, color, align)
	local icon_x, icon_y = centre(spec, x, y, w, h, align)
	d:text_center_fit(text, size, icon_x, icon_y, z, spec.w, spec.h, color, FONT.glyph)
end

local FADE = 0.42
local faded = setmetatable({}, { __mode = "k" })

---@param color argb_table
---@return argb_table
local function fade(color)
	local out = faded[color]
	if not out then
		out = { math.floor(color[1] * FADE + 0.5), color[2], color[3], color[4] }
		faded[color] = out
	end
	return out
end

---@class FolderPalette
---@field front argb_table     body
---@field backing argb_table   tab + top outline behind the body
---@field grad argb_table      shading gradient over the body

local FOLDER_SHADE = 0.7
local FOLDER_GRAD_ALPHA = 150
local folder_palettes = setmetatable({}, { __mode = "k" })

---@param color argb_table | FolderPalette
---@return FolderPalette
local function folder_palette(color)
	if color.front then
		return color
	end
	local palette = folder_palettes[color]
	if not palette then
		local red = math.floor(color[2] * FOLDER_SHADE + 0.5)
		local green = math.floor(color[3] * FOLDER_SHADE + 0.5)
		local blue = math.floor(color[4] * FOLDER_SHADE + 0.5)
		palette = {
			front = color,
			backing = { color[1], red, green, blue },
			grad = { FOLDER_GRAD_ALPHA, red, green, blue },
		}
		folder_palettes[color] = palette
	end
	return palette
end

local INFO_LETTER_COLOR = Color.black(255, true)

function EditorIcons.draw_info_icon(d, x, y, z, w, h, color, backing_color, align)
	local icon_x, icon_y = centre(SPEC.info, x, y, w, h, align)
	d:rect_rounded(icon_x, icon_y, z, SPEC.info.w, SPEC.info.h, color)
	d:text_center(
		"i",
		13,
		icon_x,
		icon_y,
		z + 1,
		SPEC.info.w,
		SPEC.info.h,
		backing_color or INFO_LETTER_COLOR,
		FONT.glyph
	)
end

function EditorIcons.draw_copy_icon(d, x, y, z, w, h, color, backing_color, align, size)
	glyph(d, GLYPH.copy, size or 15, SPEC.copy, x, y, z, w, h, color, align)
end

local PASTE_COLOR = Color.orange(255, true)
local PASTE_PLUS_COLOR = Color.black(180, true)

function EditorIcons.draw_paste_icon(d, x, y, z, w, h, color, backing_color, align)
	glyph(d, GLYPH.copy, 17, SPEC.copy, x, y, z, w, h, PASTE_COLOR, align)
	glyph(d, "+", 14, SPEC.paste_plus, x + 1, y, z, w, h, PASTE_PLUS_COLOR, align)
end

function EditorIcons.draw_darktide_icon(d, x, y, z, w, h, color, backing_color)
	glyph(d, GLYPH.darktide_d, 19, SPEC.darktide, x, y, z, w, h, color)
end

local trash_icon_material = "content/ui/materials/icons/player_states/lugged"

---@param d Draw
---@param align? EditorIconAlign
---@return number?, number?  nil until the package is in
local function lugged(d, x, y, z, w, h, color, align)
	if not MaterialDeps.ready_to_draw(trash_icon_material) then
		return nil
	end
	local icon_x, icon_y = centre(SPEC.trash, x, y, w, h, align)
	d:texture(trash_icon_material, icon_x, icon_y, z + 2, SPEC.trash.w, SPEC.trash.h, color, mod.dl.uv.clip_top(0.67))
	return icon_x, icon_y
end

function EditorIcons.draw_trash_icon(d, x, y, z, w, h, color, backing_color, align)
	local icon_x, icon_y = lugged(d, x, y, z, w, h, color, align)
	if icon_x then

		d:rect(icon_x + 10, icon_y + 12, z + 3, 6, 8, color)
	end
end

function EditorIcons.draw_restore_icon(d, x, y, z, w, h, color, backing_color, align)
	lugged(d, x, y, z, w, h, color, align)
end

local caret_to_left_material = "content/ui/materials/hud/backgrounds/weapon_frame_arrow"

---@param d Draw
local function caret_pair(d, x, y, z, w, h, color, top_dy, top_angle, bottom_dy, bottom_angle)
	if not MaterialDeps.ready_to_draw(caret_to_left_material) then
		return
	end
	local icon_x, icon_y = centre(SPEC.collapse, x, y, w, h)
	local caret_size = SPEC.collapse.w
	d:texture(caret_to_left_material, icon_x, icon_y + top_dy, z + 5, caret_size, caret_size, color, nil, top_angle)
	d:texture(
		caret_to_left_material,
		icon_x,
		icon_y + bottom_dy,
		z + 5,
		caret_size,
		caret_size,
		color,
		nil,
		bottom_angle
	)
end

---@param d Draw
function EditorIcons.draw_expand_all_icon(d, x, y, z, w, h, color, backing_color)
	caret_pair(d, x, y, z, w, h, color, 0, -90, 10, 90)
end

---@param d Draw
function EditorIcons.draw_collapse_all_icon(d, x, y, z, w, h, color, backing_color)
	caret_pair(d, x, y, z, w, h, color, 1, 90, 9, 270)
end

local CARET_FLIPPED_UV = mod.dl.uv.flip_x()

---@param d Draw
---@param uvs uv|nil
---@param angle number
local function caret(d, x, y, z, w, h, color, uvs, angle)
	if not MaterialDeps.ready_to_draw(caret_to_left_material) then
		return
	end
	local icon_x, icon_y = centre(SPEC.submenu, x, y, w, h)
	d:texture(caret_to_left_material, icon_x, icon_y, z + 5, SPEC.submenu.w, SPEC.submenu.h, color, uvs, angle)
end

---@param d Draw
function EditorIcons.draw_submenu_caret(d, x, y, z, w, h, color)
	caret(d, x, y, z, w, h, color, nil, 180)
end

---@param d Draw
function EditorIcons.draw_caret_left_icon(d, x, y, z, w, h, color)
	caret(d, x, y, z, w, h, color, nil, 0)
end

EditorIcons.draw_fold_closed_icon = EditorIcons.draw_submenu_caret

---@param d Draw
function EditorIcons.draw_fold_open_icon(d, x, y, z, w, h, color)
	caret(d, x, y, z, w, h, color, CARET_FLIPPED_UV, -90)
end

function EditorIcons.draw_library_icon(d, x, y, z, w, h, color, backing_color)
	local icon_x, icon_y = centre(SPEC.library, x, y, w, h)
	local square_size = 5.25
	local square_step = square_size + 3

	d:rect(icon_x, icon_y, z, square_size, square_size, color)
	d:rect(icon_x + square_step, icon_y, z, square_size, square_size, fade(color))
	d:rect(icon_x, icon_y + square_step, z, square_size, square_size, color)
	d:rect(icon_x + square_step, icon_y + square_step, z, square_size, square_size, color)
end

---@param d Draw
---@param align? EditorIconAlign
---@return number, number
local function plus_badge(d, x, y, z, w, h, color, align)
	local icon_x, icon_y = centre(SPEC.add, x, y, w, h, align)
	d:text_left("+", 14, icon_x, icon_y, z + 3, 8, 8, color)
	return icon_x, icon_y
end

function EditorIcons.draw_add_block_icon(d, x, y, z, w, h, color, backing_color, align)
	local icon_x, icon_y = plus_badge(d, x, y, z, w, h, color, align)
	d:rect(icon_x + 7, icon_y + 7, z + 4, 10, 10, { 255, 66, 66, 66 })
	d:outline(icon_x + 7, icon_y + 7, z + 4, 10, 10, color)
end

function EditorIcons.draw_add_block_icon_simple(d, x, y, z, w, h, color, backing_color, align)
	local icon_x, icon_y = centre(SPEC.block_simple, x, y, w, h, align)
	d:rect(icon_x, icon_y, z + 4, 10, 10, { 255, 66, 66, 66 })
	d:outline(icon_x, icon_y, z + 4, 10, 10, color)
end

function EditorIcons.draw_block_icon_slim(d, x, y, z, w, h, color)
	local spec = SPEC.block_slim
	local icon_x, icon_y = centre(spec, x, y, w, h)
	d:rect(icon_x, icon_y, z + 4, spec.w, spec.h, { 255, 66, 66, 66 })
	d:outline(icon_x, icon_y, z + 4, spec.w, spec.h, color)
end

local gradient_to_t = "content/ui/materials/gradients/gradient_vertical"

---@param d Draw
---@param palette FolderPalette
local function folder_at(d, x, y, z, palette, is_open)
	d:rect(x, y, z + 4, 7, 7, palette.backing) 
	d:rect(x, y + 2, z + 4, 11, 7, palette.backing) 
	local open_diff = is_open and 1 or -1
	d:rect(x, y + 4 + open_diff, z + 4, 11, 7 - open_diff, palette.front) 
	d:texture(gradient_to_t, x, y + 4 + open_diff, z + 5, 11, 7 - open_diff, palette.grad)
end

function EditorIcons.draw_trash_folder_icon(d, x, y, z, w, h, color, backing_color)
	local icon_x, icon_y = centre(SPEC.folder, x, y, w, h)
	folder_at(d, icon_x, icon_y, z, folder_palette(color), false)
end

function EditorIcons.draw_trash_folder_open_icon(d, x, y, z, w, h, color, backing_color)
	local icon_x, icon_y = centre(SPEC.folder, x, y, w, h)
	folder_at(d, icon_x, icon_y, z, folder_palette(color), true)
end

local GROUP_SQUARE_SIZE = 6
local GROUP_SQUARE_GAP = 1
local GROUP_FILL_SHADE = 0.3
local group_fills = setmetatable({}, { __mode = "k" })

---@param color argb_table
---@return argb_table
local function group_fill(color)
	local fill = group_fills[color]
	if not fill then
		fill = {
			255,
			math.floor(color[2] * GROUP_FILL_SHADE),
			math.floor(color[3] * GROUP_FILL_SHADE),
			math.floor(color[4] * GROUP_FILL_SHADE),
		}
		group_fills[color] = fill
	end
	return fill
end

---@param d Draw
local function group_square(d, x, y, z, fill, color)
	d:rect(x, y, z, GROUP_SQUARE_SIZE, GROUP_SQUARE_SIZE, fill)
	d:outline(x, y, z, GROUP_SQUARE_SIZE, GROUP_SQUARE_SIZE, color)
end

local GROUP_TOP_INSET = 4

local GROUP_BADGE_OFFSET = 5

---@param d Draw
local function group_squares(d, x, y, z, color)
	local fill = group_fill(color)
	local step = GROUP_SQUARE_SIZE + GROUP_SQUARE_GAP

	group_square(d, x + GROUP_TOP_INSET, y, z, fill, color)
	group_square(d, x, y + step, z, fill, color)
	group_square(d, x + step, y + step, z, fill, color)
end

function EditorIcons.draw_group_icon(d, x, y, z, w, h, color, backing_color)
	local icon_x, icon_y = centre(SPEC.group, x, y, w, h)
	group_squares(d, icon_x, icon_y, z, color)
end

function EditorIcons.draw_add_group_icon(d, x, y, z, w, h, color, backing_color)
	local icon_x, icon_y = plus_badge(d, x, y, z, w, h, color)
	group_squares(d, icon_x + GROUP_BADGE_OFFSET, icon_y + GROUP_BADGE_OFFSET, z, color)
end

function EditorIcons.draw_add_progress_bar_node_icon(d, x, y, z, w, h, color, backing_color, align)
	local icon_x, icon_y = plus_badge(d, x, y, z, w, h, color, align)
	d:rect(icon_x + 1, icon_y + 11, z + 2, 16, 6, fade(color)) 
	d:rect(icon_x + 1, icon_y + 11, z + 3, 11, 6, color) 
end

function EditorIcons.draw_add_rect_node_icon(d, x, y, z, w, h, color, backing_color, align)
	local icon_x, icon_y = plus_badge(d, x, y, z, w, h, color, align)
	d:rect(icon_x + 7, icon_y + 7, z + 3, 10, 10, color)
end

function EditorIcons.draw_add_text_node_icon(d, x, y, z, w, h, color, backing_color, align)
	local icon_x, icon_y = plus_badge(d, x, y, z, w, h, color, align)
	d:text_left("T", 17, icon_x + 8, icon_y + 3, z + 3, 17, 17, color, FONT.text, false)
end

function EditorIcons.draw_add_progress_bar_node_icon_simple(d, x, y, z, w, h, color, backing_color, align)
	local icon_x, icon_y = centre(SPEC.progress_bar_node_simple, x, y, w, h, align)
	d:rect(icon_x, icon_y, z + 2, 16, 6, fade(color)) 
	d:rect(icon_x, icon_y, z + 3, 11, 6, color) 
end

function EditorIcons.draw_add_rect_node_icon_simple(d, x, y, z, w, h, color, backing_color, align)
	local icon_x, icon_y = centre(SPEC.rect_node_simple, x, y, w, h, align)
	d:rect(icon_x, icon_y, z + 3, 10, 10, color)
end

function EditorIcons.draw_add_text_node_icon_simple(d, x, y, z, w, h, color, backing_color, align)
	local spec = SPEC.text_node_simple
	local icon_x, icon_y = centre(spec, x, y, w, h, align)
	d:text_center_fit("T", 16, icon_x, icon_y, z + 3, spec.w, spec.h, color, FONT.text, false)
end

function EditorIcons.draw_progress_bar_node_icon_slim(d, x, y, z, w, h, color)
	local spec = SPEC.progress_bar_node_slim
	local icon_x, icon_y = centre(spec, x, y, w, h)
	d:rect(icon_x, icon_y, z + 2, spec.w, spec.h, fade(color)) 
	d:rect(icon_x, icon_y, z + 3, 6, spec.h, color) 
end

function EditorIcons.draw_rect_node_icon_slim(d, x, y, z, w, h, color)
	local spec = SPEC.rect_node_slim
	local icon_x, icon_y = centre(spec, x, y, w, h)
	d:rect(icon_x, icon_y, z + 3, spec.w, spec.h, color)
end

function EditorIcons.draw_text_node_icon_slim(d, x, y, z, w, h, color)
	local spec = SPEC.text_node_slim
	local icon_x, icon_y = centre(spec, x, y, w, h)
	d:text_center_fit("T", 13, icon_x, icon_y, z + 3, spec.w, spec.h, color, FONT.text, false)
end

function EditorIcons.draw_workspace_icon(d, x, y, z, w, h, color)
	local spec = SPEC.workspace
	local icon_x, icon_y = centre(spec, x, y, w, h)
	d:text_center_fit("Ws", 11, icon_x, icon_y, z + 3, spec.w, spec.h, color, FONT.text, false)
end

local GRID_MATERIAL = "content/ui/materials/talent_builder/icon_grid"

function EditorIcons.draw_grid_icon(d, x, y, z, w, h, color, backing_color, align, size_addition)
	local icon_x, icon_y = centre(SPEC.grid, x, y, w, h)
	d:texture(
		GRID_MATERIAL,
		icon_x,
		icon_y,
		z,
		SPEC.grid.w + (size_addition or 0),
		SPEC.grid.h + (size_addition or 0),
		color,
		nil,
		nil,
		true
	)
end

---@param d Draw
---@param spec EditorIconSpec
---@param align? EditorIconAlign
---@return number, number
local function texture_icon(d, material, spec, x, y, z, w, h, color, align)
	local icon_x, icon_y = centre(spec, x, y, w, h, align)
	d:texture(material, icon_x, icon_y, z, spec.w, spec.h, color, nil, spec.rotation or nil, true)
	return icon_x, icon_y
end

local code_editor_material = "content/ui/materials/icons/system/settings/category_video"
local raw_names_material = "content/ui/materials/icons/generic/experience"

local EYE_MATERIAL = {
	visible = "content/ui/materials/hud/interactions/icons/attention",
	hidden = "content/ui/materials/icons/circumstances/ventilation_purge_01",
	dynamic = "content/ui/materials/icons/item_types/cryptic_lens_color",
	script_error = "content/ui/materials/icons/mission_types/mission_type_06",
}

function EditorIcons.draw_code_editor_icon(d, x, y, z, w, h, color, backing_color)
	texture_icon(d, code_editor_material, SPEC.code_editor, x, y, z, w, h, color)
end

function EditorIcons.draw_search_icon(d, x, y, z, w, h, color, backing_color, align)
	glyph(d, GLYPH.magnifying_glass, 17, SPEC.search, x, y, z, w, h, color, align)
end

local block_script_material = "content/ui/materials/icons/system/settings/category_keybindings"

function EditorIcons.draw_block_script_icon(d, x, y, z, w, h, color, backing_color)
	texture_icon(d, block_script_material, SPEC.block_script, x, y, z, w, h, color)
end

local SAVE_CORNER = 3
local SAVE_SHUTTER = { x = 3, y = 0, w = 6, h = 4 }
local SAVE_SLOT = { x = 6, y = 1, w = 2, h = 2 }
local SAVE_LABEL = { x = 2, y = 8, w = 10, h = 5 }

function EditorIcons.draw_save_icon(d, x, y, z, w, h, color, backing_color)
	local spec = SPEC.save
	local icon_x, icon_y = centre(spec, x, y, w, h)
	local body_w = spec.w - SAVE_CORNER
	d:rect(icon_x, icon_y, z, body_w, SAVE_CORNER, color)
	d:rect(icon_x, icon_y + SAVE_CORNER, z, spec.w, spec.h - SAVE_CORNER, color)
	d:triangle(
		icon_x + body_w,
		icon_y,
		icon_x + spec.w,
		icon_y + SAVE_CORNER,
		icon_x + body_w,
		icon_y + SAVE_CORNER,
		z + 1, 
		color
	)
	if backing_color then
		local r = SAVE_SHUTTER
		d:rect(icon_x + r.x, icon_y + r.y, z + 1, r.w, r.h, backing_color)
		r = SAVE_LABEL
		d:rect(icon_x + r.x, icon_y + r.y, z + 1, r.w, r.h, backing_color)
		r = SAVE_SLOT
		d:rect(icon_x + r.x, icon_y + r.y, z + 2, r.w, r.h, color)
	end
end

function EditorIcons.draw_import_export_icon(d, x, y, z, w, h, color, backing_color, align)
	glyph(d, GLYPH.usb, 17, SPEC.import_export, x, y, z, w, h, color)
end

local DRAG_HANDLE_MATERIAL = "content/ui/materials/icons/generic/details"

local DRAG_HANDLE_COLUMN_GAP = 5

---@param d Draw
---@param spec EditorIconSpec
local function drag_handle(d, spec, x, y, z, w, h, color)
	local half_gap = DRAG_HANDLE_COLUMN_GAP / 2
	texture_icon(d, DRAG_HANDLE_MATERIAL, spec, x - half_gap, y, z, w, h, color)
	texture_icon(d, DRAG_HANDLE_MATERIAL, spec, x + half_gap, y, z, w, h, color)
end

function EditorIcons.draw_drag_handle_icon(d, x, y, z, w, h, color, backing_color)
	drag_handle(d, SPEC.drag_handle, x, y, z, w, h, color)
end

local EYE_CHIP = {
	size = 4, 
	visible_color = { 255, 130, 225, 140 },
	hidden_color = { 255, 250, 190, 90 },
}

function EditorIcons.draw_eye_visible_icon(d, x, y, z, w, h, color, backing_color, align)
	texture_icon(d, EYE_MATERIAL.visible, SPEC.eye_visible, x, y, z, w, h, color, align)
end

function EditorIcons.draw_eye_hidden_icon(d, x, y, z, w, h, color, backing_color, align)
	texture_icon(d, EYE_MATERIAL.hidden, SPEC.eye_hidden, x, y, z, w, h, color, align)
end

function EditorIcons.draw_eye_dynamic_icon(d, x, y, z, w, h, color, backing_color, align)
	texture_icon(d, EYE_MATERIAL.dynamic, SPEC.eye, x, y, z, w, h, color, align)
	texture_icon(d, EYE_MATERIAL.dynamic, SPEC.eye, x, y, z, w, h, color, align)
end

function EditorIcons.draw_eye_script_error_icon(d, x, y, z, w, h, color, backing_color, align)
	texture_icon(d, EYE_MATERIAL.script_error, SPEC.eye, x, y, z, w, h, color, align)
end

---@param d Draw
---@param align? EditorIconAlign
function EditorIcons.draw_eye_force_visible_icon(d, x, y, z, w, h, color, backing_color, align)
	local icon_x, icon_y = texture_icon(d, EYE_MATERIAL.visible, SPEC.eye_visible, x, y, z, w, h, color, align)
	d:rect(
		icon_x + SPEC.eye_visible.w - EYE_CHIP.size - 3,
		icon_y + 3,
		z + 1,
		EYE_CHIP.size,
		EYE_CHIP.size,
		EYE_CHIP.visible_color
	)
end

function EditorIcons.draw_eye_force_hidden_icon(d, x, y, z, w, h, color, backing_color, align)
	local icon_x, icon_y = texture_icon(d, EYE_MATERIAL.hidden, SPEC.eye_hidden, x, y, z, w, h, color, align)
	d:rect(
		icon_x + SPEC.eye_hidden.w - EYE_CHIP.size,
		icon_y,
		z + 1,
		EYE_CHIP.size,
		EYE_CHIP.size,
		EYE_CHIP.hidden_color
	)
end

local MOVE_MATERIAL = {
	border = "content/ui/materials/frames/frame_tile_1px",
	fill = "content/ui/materials/bars/plain_thin_end",
}

local MOVE_ONE_SPEC = {
	a = new_spec({ w = 9, h = 8, nudge_x = -1, nudge_y = -1 }),
	b = new_spec({ w = 9, h = 8, nudge_x = 2, nudge_y = 2 }),
	c = new_spec({ w = 9, h = 8, nudge_x = 2, nudge_y = 2 }),
}

local MOVE_ALL_SPEC = {
	a = new_spec({ w = 8, h = 6, nudge_x = -3, nudge_y = -3 }),
	b = new_spec({ w = 8, h = 6, nudge_x = 0, nudge_y = 0 }),
	c = new_spec({ w = 8, h = 6, nudge_x = 0, nudge_y = 0 }),
	d = new_spec({ w = 8, h = 6, nudge_x = 3, nudge_y = 3 }),
	e = new_spec({ w = 8, h = 6, nudge_x = 3, nudge_y = 3 }),
}

local MOVE_TO_COLOR = { 255, 34, 219, 188 }
local SEND_TO_COLOR = { 255, 255, 64, 180 }

function EditorIcons.draw_move_forward_icon(d, x, y, z, w, h, color, backing_color, align)
	local spec = MOVE_ONE_SPEC
	texture_icon(d, MOVE_MATERIAL.border, spec.a, x, y, z, w, h, color, align)
	texture_icon(d, MOVE_MATERIAL.fill, spec.b, x, y, z + 1, w, h, MOVE_TO_COLOR, align)
	texture_icon(d, MOVE_MATERIAL.border, spec.c, x, y, z + 2, w, h, MOVE_TO_COLOR, align)
end

function EditorIcons.draw_move_backward_icon(d, x, y, z, w, h, color, backing_color, align)
	local spec = MOVE_ONE_SPEC
	texture_icon(d, MOVE_MATERIAL.border, spec.a, x, y, z, w, h, MOVE_TO_COLOR, align)
	texture_icon(d, MOVE_MATERIAL.fill, spec.b, x, y, z + 1, w, h, backing_color, align)
	texture_icon(d, MOVE_MATERIAL.border, spec.c, x, y, z + 2, w, h, color, align)
end

function EditorIcons.draw_move_to_back_icon(d, x, y, z, w, h, color, backing_color, align)
	local spec = MOVE_ALL_SPEC
	texture_icon(d, MOVE_MATERIAL.border, spec.a, x, y, z, w, h, SEND_TO_COLOR, align)

	texture_icon(d, MOVE_MATERIAL.fill, spec.b, x, y, z + 1, w, h, backing_color, align)
	texture_icon(d, MOVE_MATERIAL.border, spec.c, x, y, z + 2, w, h, color, align)

	texture_icon(d, MOVE_MATERIAL.fill, spec.d, x, y, z + 3, w, h, backing_color, align)
	texture_icon(d, MOVE_MATERIAL.border, spec.e, x, y, z + 4, w, h, color, align)
end

function EditorIcons.draw_move_to_front_icon(d, x, y, z, w, h, color, backing_color, align)
	local spec = MOVE_ALL_SPEC
	texture_icon(d, MOVE_MATERIAL.border, spec.a, x, y, z, w, h, color, align)

	texture_icon(d, MOVE_MATERIAL.fill, spec.b, x, y, z + 1, w, h, backing_color, align)
	texture_icon(d, MOVE_MATERIAL.border, spec.c, x, y, z + 2, w, h, color, align)

	texture_icon(d, MOVE_MATERIAL.fill, spec.d, x, y, z + 3, w, h, SEND_TO_COLOR, align)
	texture_icon(d, MOVE_MATERIAL.border, spec.e, x, y, z + 4, w, h, SEND_TO_COLOR, align)
end

EditorIcons.draw_save_to_library_icon = EditorIcons.draw_library_icon

function EditorIcons.draw_raw_names_icon(d, x, y, z, w, h, color, backing_color)
	texture_icon(d, raw_names_material, SPEC.raw_names, x, y, z, w, h, color)
end

local INSERT_PLUS_THICKNESS = 2

---@param d Draw
function EditorIcons.draw_insert_plus_icon(d, x, y, z, w, h, color, backing_color)
	local spec = SPEC.insert_plus
	local icon_x, icon_y = centre(spec, x, y, w, h)
	local thickness = INSERT_PLUS_THICKNESS

	d:rect(icon_x + math.floor((spec.w - thickness) / 2), icon_y, z + 2, thickness, spec.h, color)
	d:rect(icon_x, icon_y + math.floor((spec.h - thickness) / 2), z + 2, spec.w, thickness, color)
end

local GROUP_LINK_SIZE = 6
local GROUP_LINK_STEP = 3

---@param d Draw
---@param flipped boolean?
local function node_group_links(d, spec, link_size, x, y, z, w, h, color, flipped)
	local icon_x, icon_y = centre(spec, x, y, w, h)
	local upper_x, lower_x = icon_x, icon_x + GROUP_LINK_STEP
	if flipped then
		upper_x, lower_x = lower_x, upper_x
	end
	d:outline(upper_x, icon_y, z, link_size, link_size, color)
	d:outline(lower_x, icon_y + GROUP_LINK_STEP, z, link_size, link_size, color)
end

function EditorIcons.draw_node_group_icon(d, x, y, z, w, h, color, backing_color)
	node_group_links(d, SPEC.node_group, GROUP_LINK_SIZE, x, y, z, w, h, color)
end

function EditorIcons.draw_node_group_icon_larger(d, x, y, z, w, h, color, backing_color)
	node_group_links(d, SPEC.node_group_larger, GROUP_LINK_SIZE + 1, x, y, z, w, h, color)
end

function EditorIcons.draw_node_group_icon_flipped(d, x, y, z, w, h, color, backing_color)
	node_group_links(d, SPEC.node_group_flipped, GROUP_LINK_SIZE + 1, x, y, z, w, h, color, true)
end

function EditorIcons.draw_padlock_closed_icon(d, x, y, z, w, h, color, backing_color, align)
	glyph(d, GLYPH.padlock_closed, 17, SPEC.padlock, x, y, z, w, h, color, align)
end

function EditorIcons.draw_command_icon(d, x, y, z, w, h, color, backing_color, align)
	glyph(d, "⌘", 17, SPEC.padlock, x, y, z, w, h, color, align)
end

function EditorIcons.draw_padlock_open_icon(d, x, y, z, w, h, color, backing_color, align)
	glyph(d, GLYPH.padlock_open, 17, SPEC.padlock, x, y, z, w, h, color, align)
end

function EditorIcons.draw_glyph_board_icon(d, x, y, z, w, h, color)
	glyph(d, GLYPH.skull, 12, SPEC.glyph_board, x, y, z, w, h, color)
end

local SECTION_MATERIAL = {
	filters = "content/ui/materials/icons/system/escape/credits",
	visibility = "content/ui/materials/icons/system/escape/party_finder",
	style = "content/ui/materials/icons/system/settings/category_common",
	value = "content/ui/materials/icons/system/settings/category_gameplay",
}

function EditorIcons.draw_section_filters_icon(d, x, y, z, w, h, color, backing_color, align)
	texture_icon(d, SECTION_MATERIAL.filters, SPEC.section, x, y, z, w, h, color, align)
end

function EditorIcons.draw_section_visibility_icon(d, x, y, z, w, h, color, backing_color, align)
	texture_icon(d, SECTION_MATERIAL.visibility, SPEC.section, x, y, z, w, h, color, align)
end

function EditorIcons.draw_section_style_icon(d, x, y, z, w, h, color, backing_color, align)
	texture_icon(d, SECTION_MATERIAL.style, SPEC.section, x, y, z, w, h, color, align)
end

function EditorIcons.draw_section_value_icon(d, x, y, z, w, h, color, backing_color, align)
	texture_icon(d, SECTION_MATERIAL.value, SPEC.section, x, y, z, w, h, color, align)
end

mod.hud_studio_editor_icons = EditorIcons

return EditorIcons
