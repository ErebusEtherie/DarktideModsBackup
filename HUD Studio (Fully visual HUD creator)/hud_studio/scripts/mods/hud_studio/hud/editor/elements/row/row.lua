
local mod = get_mod("hud_studio")

if mod.hud_studio_row_component then
	return mod.hud_studio_row_component
end

local UnsavedIndicator =
	mod:core(mod.hud_studio_unsaved_indicator_component, "hud/editor/elements/block_library/unsaved_indicator")
local Swatch = mod:core(mod.hud_studio_swatch_component, "hud/editor/elements/row/swatch")
local EyeToggle = mod:core(mod.hud_studio_eye_toggle_component, "hud/editor/elements/row/eye_toggle")
local Tooltip = mod:core(mod.hud_studio_tooltip_component, "hud/editor/elements/tooltip/tooltip")
local EditorIcons = mod:core(mod.hud_studio_editor_icons, "hud/editor/elements/icon/editor_icons")
local C = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants")
local CursorState = mod:core(mod.hud_studio_cursor_state, "hud/editor/input/cursor_state")
local TextMetrics = mod:core(mod.hud_studio_text_metrics, "hud/editor/input/text/text_metrics")

local ROW_FONT_SIZE = 13 
local CHIP_FONT_SIZE = 12
local CHIP_STACK_FONT_SIZE = 11 
local LABEL_FONT = mod.dl.fonts.validated("arial")

local STRIPE_UVS = mod.dl.uv.flip_x()

local GEO = {
	ROW_H = 30,
	ROW_INDENT = 32,
	SWATCH_PAD = 6,
	SWATCH_SIZE = 0, 
	LABEL_GAP = 2, 
	ICON_W = 13, 
	ICON_GAP = 6, 
	CHIP_W = 57, 
	CHIP_H = 16,

	CHIP_STACK_H = 13,
	CHIP_GAP = 6,
	ROW_H_HALF = 0,

	GROUP_BAR_INSET = 8, 
	GROUP_BAR_W = 2,
	GROUP_BADGE = 12,
	TAG_W = 3, 
	GLYPH_W = 16, 
	GLYPH_GAP = 2, 
	GLYPH_SIZE = 14,
}

local COLOR = {
	TEXT = { 255, 255, 255, 255 },
	CARET_DISABLED = { 255, 120, 120, 120 },
	TREE = C.COLOR.TREE_LINE,
	PADLOCK = { 255, 28, 220, 190 },
	GROUP = { 255, 8, 200, 170 },
	GROUP_HOVER = { 255, 120, 255, 230 },
	GROUP_ICON = { 255, 20, 40, 36 },
	NORMAL = { 255, 82, 82, 82 },
	TRASHED = { 150, 82, 82, 82 },
	HOVER = { 255, 90, 90, 90 },
	SELECTED = C.COLOR.ROW_SELECTED,

	CHIP = { 255, 250, 190, 90 },
	OUTLINE = { 255, 66, 66, 66 },

	TRASH_FOLDER = { 255, 200, 200, 200 },
	GLYPH_PLACEHOLDER = { 120, 255, 255, 255 },
}

local UNGROUP_TOOLTIP = "Ungroup"
local UNLOCK_TOOLTIP = "Unlock"

local FORCED_TINT_STRENGTH = 0.25

local forced_fills = {}

local function forced_fill(fill, tint)
	local by_tint = forced_fills[fill]
	if not by_tint then
		by_tint = {}
		forced_fills[fill] = by_tint
	end
	local blended = by_tint[tint]
	if not blended then
		blended = { fill[1] }
		for channel = 2, 4 do
			blended[channel] = math.floor(fill[channel] + (tint[channel] - fill[channel]) * FORCED_TINT_STRENGTH + 0.5)
		end
		by_tint[tint] = blended
	end
	return blended
end

local LOCK_DIM_ALPHA = 200

local lock_dims = {}

local function lock_dim(fill)
	local dim = lock_dims[fill]
	if not dim then
		dim = { LOCK_DIM_ALPHA, fill[2], fill[3], fill[4] }
		lock_dims[fill] = dim
	end
	return dim
end

local function draw_padlock(d, lock, x, y, w, h, z)
	local hovered, clicked = false, false
	if lock.on_unlock then
		hovered, clicked = CursorState.test(d, lock.id, x, y, w, h, z)
	end
	local draw = hovered and EditorIcons.draw_padlock_open_icon or EditorIcons.draw_padlock_closed_icon
	draw(d, x, y, z + 1, w, h, COLOR.PADLOCK)
	if hovered then
		Tooltip.draw(d, UNLOCK_TOOLTIP)
	end
	if clicked then
		lock.on_unlock(lock.block_index, lock.node_index)
	end
end

local glyph_ids = setmetatable({}, { __mode = "k" })

local GLYPH_PLACEHOLDER = mod.dl.icons.icons.happy_face

local function draw_glyph_tag(d, tag, x, y, z)
	local w, h = GEO.GLYPH_W, GEO.ROW_H
	local hovered, pressed = false, false
	if tag.on_press then
		local id = glyph_ids[tag.key]
		if not id then
			id = { glyph_tag = true }
			glyph_ids[tag.key] = id
		end

		local _clicked, _released
		hovered, _clicked, _released, pressed = CursorState.test(d, id, x, y, w, h, z)
	end
	local color = hovered and COLOR.GROUP_HOVER or tag.text and COLOR.TEXT or COLOR.GLYPH_PLACEHOLDER
	d:text_center(tag.text or GLYPH_PLACEHOLDER, GEO.GLYPH_SIZE, x, y, z + 1, w, h, color, TextMetrics.FONT)
	if pressed then
		tag.on_press(tag, { x = x, y = y, w = w, h = h })
	end
end

local Row = {}

---@param id any
---@return boolean
function Row.is_glyph_id(id)
	return type(id) == "table" and id.glyph_tag == true
end

---@param opts table  Row.draw's
---@return boolean
function Row.lock_is_icon(opts)
	return opts.lock ~= nil and opts.caret ~= nil
end

local function apply_compact()
	local compact = mod:get("editor_compact_rows") == true
	GEO.ROW_H = compact and 21 or 27

	GEO.ROW_INDENT = compact and 24 or 32
	GEO.SWATCH_PAD = compact and 3 or 5
	ROW_FONT_SIZE = compact and 12 or 13
	GEO.CARET_SIZE = compact and 5 or nil 
	GEO.SWATCH_SIZE = GEO.ROW_H - GEO.SWATCH_PAD * 2
	GEO.ROW_H_HALF = GEO.ROW_H / 2

	GEO.TREE_X = GEO.SWATCH_PAD + math.floor(GEO.SWATCH_SIZE / 2)
	Row.ROW_H = GEO.ROW_H
	Row.ROW_INDENT = GEO.ROW_INDENT
end

apply_compact()
if mod.dl and mod.dl.settings then
	mod.dl.settings.hook_settings_changed(function(setting_id)
		if setting_id == "editor_compact_rows" then
			apply_compact()
		end
	end)
end

local CARET_HALF = 12.5

---@param x number      panel left edge
---@param row_y number  row top
---@param indent? number
---@return number x, number y, number w, number h
function Row.caret_rect(x, row_y, indent)
	return x + (indent or 0) + GEO.SWATCH_PAD, row_y + GEO.SWATCH_PAD, GEO.SWATCH_SIZE, GEO.SWATCH_SIZE
end

---@param group_index integer  1 = the group's top row
---@param group_count integer
---@return boolean
function Row.is_badge_row(group_index, group_count)
	return group_index == math.ceil(group_count / 2)
end

---@param x number      panel left edge
---@param indent? number
---@return number
local function after_swatch_x(x, indent)
	return x + (indent or 0) + GEO.SWATCH_PAD + GEO.SWATCH_SIZE + GEO.SWATCH_PAD + GEO.LABEL_GAP
end

---@param x number        panel left edge
---@param row_y number    row top
---@param w number        panel width
---@param indent? number
---@param has_eye? boolean   the row reserves the eye slice
---@param has_chip? boolean  the row reserves the chip slice left of the eye
---@param has_icon? boolean  the row draws an icon before its label
---@param has_tag? boolean   the row draws a glyph tag before its label
---@return table rect
function Row.label_rect(x, row_y, w, indent, has_eye, has_chip, has_icon, has_tag)
	local label_x = after_swatch_x(x, indent)
		+ (has_icon and (GEO.ICON_W + GEO.ICON_GAP) or 0)
		+ (has_tag and (GEO.GLYPH_W + GEO.GLYPH_GAP) or 0)
	local eye_reserve = has_eye and (EyeToggle.SIZE + EyeToggle.RIGHT_PAD + GEO.SWATCH_PAD) or 0
	local chip_reserve = has_chip and (GEO.CHIP_W + GEO.CHIP_GAP) or 0
	return {
		x = label_x,
		y = row_y,
		w = w - (label_x - x) - GEO.SWATCH_PAD - eye_reserve - chip_reserve,
		h = GEO.ROW_H,
	}
end

---@param x number      panel left edge
---@param row_y number  row top
---@param w number      panel width
---@param index number?
---@param count number?
---@return table rect
function Row.chip_rect(x, row_y, w, index, count)
	count = count or 1
	index = index or 1
	local eye = EyeToggle.rect(x, row_y, w, GEO.ROW_H)
	local h = count > 1 and GEO.CHIP_STACK_H or GEO.CHIP_H
	local stack_h = h * count
	return {
		x = eye.x - GEO.CHIP_GAP - GEO.CHIP_W,
		y = row_y + math.floor((GEO.ROW_H - stack_h) / 2) + (index - 1) * h,
		w = GEO.CHIP_W,
		h = h,
	}
end

function Row.draw(d, x, row_y, w, z, opts)
	opts = opts or {}

	local indent = opts.indent or 0

	local fill = (opts.selected and COLOR.SELECTED) or (opts.hovered and COLOR.HOVER) or opts.color or COLOR.NORMAL

	local eye = opts.eye
	if eye and eye.dynamic and not eye.error and (eye.state == "on" or eye.state == "off") then
		fill = forced_fill(fill, eye.state == "on" and EyeToggle.TINT.GREEN or EyeToggle.TINT.ORANGE)
	end
	local ox = 1
	local fill_x = x + indent + ox
	d:rect_rounded(fill_x, row_y, z, w - indent - (ox * 2), GEO.ROW_H, fill)

	local stripe_color = opts.row_color and C.ROW_COLOR[opts.row_color]
	if stripe_color then
		d:rect_rounded(fill_x, row_y, z + 1, GEO.TAG_W, GEO.ROW_H, stripe_color, STRIPE_UVS)
	end

	if opts.is_ghost_row then
		d:text_center("empty", 12, fill_x, row_y, z + 1, w - indent - (ox * 2), GEO.ROW_H, Color.white(150, true))
	end

	w = w - 2

	local swatch_x = fill_x + GEO.SWATCH_PAD
	local swatch_y = row_y + GEO.SWATCH_PAD
	if opts.caret then

		d:caret(
			swatch_x + GEO.SWATCH_SIZE / 2 - CARET_HALF,
			swatch_y + GEO.SWATCH_SIZE / 2 - CARET_HALF,
			z + 2,
			opts.caret.open,
			opts.caret.disabled and COLOR.CARET_DISABLED or COLOR.TEXT,
			GEO.CARET_SIZE
		)
	elseif opts.trash_folder then

		local draw_trash_folder = opts.trash_folder.open and EditorIcons.draw_trash_folder_open_icon
			or EditorIcons.draw_trash_folder_icon
		draw_trash_folder(d, swatch_x, swatch_y, z, GEO.SWATCH_SIZE, GEO.SWATCH_SIZE, COLOR.TRASH_FOLDER, fill)
	elseif opts.swatch then
		Swatch.draw(d, opts.swatch, swatch_x, swatch_y, z + 2, GEO.SWATCH_SIZE)

		if opts.lock then
			d:rect(swatch_x, swatch_y, z + 8, GEO.SWATCH_SIZE, GEO.SWATCH_SIZE, lock_dim(fill))
			draw_padlock(d, opts.lock, swatch_x, swatch_y, GEO.SWATCH_SIZE, GEO.SWATCH_SIZE, z + 8)
		end
	end

	local icon = opts.icon
	local has_icon = icon ~= nil or Row.lock_is_icon(opts)
	if icon then
		icon.draw(d, after_swatch_x(x, indent), row_y, z + 2, GEO.ICON_W, GEO.ROW_H, icon.color, fill)
	elseif Row.lock_is_icon(opts) then

		draw_padlock(d, opts.lock, after_swatch_x(x, indent), row_y, GEO.ICON_W, GEO.ROW_H, z + 6)
	end

	local tag = opts.tag
	if tag then
		draw_glyph_tag(
			d,
			tag,
			after_swatch_x(x - 2, indent) + (has_icon and (GEO.ICON_W + GEO.ICON_GAP) or 0),
			row_y,
			z + 6
		)
	end

	if opts.tree then
		local alpha = d:alpha()

		if not opts.is_ghost_row then
			d:set_alpha(1)
		end

		local trunks = opts.tree.trunks
		if trunks then
			for level = 1, #trunks do
				if trunks[level] then
					d:rect(x + (level - 1) * GEO.ROW_INDENT + GEO.TREE_X + 1, row_y, z + 5, 1, GEO.ROW_H, COLOR.TREE)
				end
			end
		end

		local stem_x = fill_x - GEO.ROW_INDENT + GEO.TREE_X
		d:rect(stem_x, row_y + GEO.ROW_H_HALF, z + 5, fill_x - stem_x, 1, COLOR.TREE)
		d:rect(stem_x, row_y, z + 5, 1, GEO.ROW_H_HALF, COLOR.TREE)
		if not opts.tree.last then

			d:rect(stem_x, row_y + GEO.ROW_H_HALF, z + 5, 1, GEO.ROW_H_HALF, COLOR.TREE)
		end

		local group_count = opts.tree.group_count
		if group_count then
			local group_index = opts.tree.group_index
			local bar_x = fill_x - GEO.GROUP_BAR_INSET
			local top = group_index == 1 and row_y + GEO.ROW_H_HALF or row_y
			local bottom = group_index == group_count and row_y + GEO.ROW_H_HALF or row_y + GEO.ROW_H
			d:rect(bar_x, top, z + 5, GEO.GROUP_BAR_W, bottom - top, COLOR.GROUP)
			if Row.is_badge_row(group_index, group_count) then
				local badge_w, badge_h = GEO.GROUP_BADGE, GEO.GROUP_BADGE + 2
				local badge_x = bar_x + math.floor((GEO.GROUP_BAR_W - badge_w) / 2)
				local badge_y = row_y + (group_count % 2 == 1 and GEO.ROW_H_HALF or GEO.ROW_H) - math.floor(badge_h / 2)
				local on_ungroup = opts.tree.on_ungroup
				local hovered, clicked = false, false
				if on_ungroup then
					hovered, clicked =
						CursorState.test(d, opts.tree.group_badge_id, badge_x, badge_y, badge_w, badge_h, z + 6)
				end
				d:rect(badge_x, badge_y, z + 6, badge_w, badge_h, hovered and COLOR.GROUP_HOVER or COLOR.GROUP)
				EditorIcons.draw_node_group_icon(d, badge_x, badge_y, z + 7, badge_w, badge_h, COLOR.GROUP_ICON)
				if hovered then
					Tooltip.draw(d, UNGROUP_TOOLTIP)
				end
				if clicked then
					on_ungroup(opts.tree.block_index, opts.tree.node_index)
				end
			end
		end

		d:set_alpha(alpha)
	end

	if not opts.editing then
		local lr = Row.label_rect(
			x,
			row_y,
			w,
			indent,
			opts.eye ~= nil,
			opts.chip ~= nil or opts.chips ~= nil,
			has_icon,
			tag ~= nil
		)
		d:text_left_fit(opts.label, ROW_FONT_SIZE, lr.x, lr.y, z + 2, lr.w, lr.h, COLOR.TEXT, LABEL_FONT)
	end

	local chips = opts.chips
	if chips or opts.chip then
		local list = chips or { opts.chip }
		local count = 0
		for c = 1, #list do
			if list[c] and list[c].show then
				count = count + 1
			end
		end
		local index = 0
		for c = 1, #list do
			local chip = list[c]
			if chip and chip.show then
				index = index + 1
				local cr = Row.chip_rect(x, row_y, w, index, count)

				d:text_right(
					chip.text,
					count > 1 and CHIP_STACK_FONT_SIZE or CHIP_FONT_SIZE,
					cr.x,
					cr.y,
					z + 2,
					cr.w,
					cr.h,
					chip.color or COLOR.CHIP,
					LABEL_FONT
				)

				if chip.tooltip and opts.hovered and d:in_rect(cr.x, cr.y, cr.w, cr.h) then
					Tooltip.draw(d, chip.tooltip)
				end
			end
		end
	end

	if opts.unsaved then
		UnsavedIndicator.draw(d, x - 1, row_y + 1, z + 5, w, { draw_tooltip = true })
	end

	if opts.eye then
		EyeToggle.draw(d, opts.eye.id, EyeToggle.rect(x, row_y, w, GEO.ROW_H), z + 6, opts.eye)
	end
end

mod.hud_studio_row_component = Row

return Row
