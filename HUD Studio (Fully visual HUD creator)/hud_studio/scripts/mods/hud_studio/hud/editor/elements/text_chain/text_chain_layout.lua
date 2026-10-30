---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_text_chain_layout then
	return mod.hud_studio_text_chain_layout
end

local C = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants")
local Singleton = mod:core(mod.hud_studio_layout_singleton, "hud/editor/elements/layout/singleton")
local Stack = mod:core(mod.hud_studio_layout_stack, "hud/editor/elements/layout/stack")
local rect, set, at, trim = Singleton.rect, Singleton.set, Singleton.at, Singleton.trim
local PANEL = C.PANEL

local floor = math.floor

---@class TextChainLayout
local TextChainLayout = {}

local TITLE_H = PANEL.TITLE_H
local PAD = 12

local STRIP_PAD = 14 
local SCROLL_BAR_H = 4 
local CHIP_H = 15 
local CHIP_GAP = 4 
local PIECE_H = 26
local PLUS_GAP = 8 
local PLUS_W = 22

local BRACKET_GAP = 4 
local BRACKET_H = 6 
local TRUNK_H = 26 
local ZONE_GAP = 60

local STACK_GAP = 6 
local MODE_W = 150
local COLUMN_W = 200
local MOVE_W = 88 
local CELL_GAP = 10

local AFFIX_W = 92 
local SEPARATOR_W = 104
local MOVE_RIGHT_GAP = 36 
local DELETE_LIFT = 50 
local VISIBILITY_LABEL_W = 80
local SIDE_LABEL_GAP = 8
local PLATE_PAD = 4 
local STYLES_GAP = 32

TextChainLayout.TITLE_H = TITLE_H
TextChainLayout.PIECE_H = PIECE_H
TextChainLayout.PIECE_MIN_W = 18

TextChainLayout.PLUS_SPAN = PLUS_GAP + PLUS_W

---@param w number
---@return number
function TextChainLayout.preview_width(w)
	return w - PAD * 2
end

local SCROLL_MARK_W = 74
local SCROLL_MARK_GAP = 6

---@param w number
---@param total number
---@return number view_w
---@return number scroll_max  0 while it fits
function TextChainLayout.preview_view(w, total)
	local full = TextChainLayout.preview_width(w)
	if total <= full then
		return full, 0
	end
	local view_w = full - (SCROLL_MARK_W + SCROLL_MARK_GAP) * 2
	return view_w, total - view_w
end

TextChainLayout.CELL_GAP = CELL_GAP

TextChainLayout.COLOR_MODE_W = 120 
TextChainLayout.COLOR_W = 290

TextChainLayout.COLOR_BINDING_W = 200
TextChainLayout.NUMBER_W = 84
TextChainLayout.HIDE_ZERO_W = 110
TextChainLayout.DELETE_W = 130

---@param ctrl FormControl
---@return boolean
local function shown(ctrl)
	return not (ctrl.hidden and ctrl.hidden())
end

---@param controls FormControl[]
---@return integer
function TextChainLayout.rows(controls)
	local count = 0
	for i = 1, #controls do
		if shown(controls[i]) then
			count = count + 1
		end
	end
	return count
end

---@param controls FormControl[]
---@param items FormItem[]|nil
---@param labels StackLabel[]|nil
---@param bare boolean|nil
---@return number height
function TextChainLayout.stack(controls, x, y, w, items, labels, bare)
	return Stack.column(controls, x, y, w, STACK_GAP, items, labels, bare)
end

---@class TextChainPiece : Rect
---@field culled boolean

---@class TextChainSideLabel : Rect
---@field text string|nil  nil = not drawn

---@class TextChainGeometry
---@field frame Rect
---@field pieces TextChainPiece[]  one per segment, in chain order
---@field scroll_max number    how far the preview scrolls; 0 when it fits
---@field scroll_bar Rect|nil  the scrollbar's track, on the strip's bottom edge; nil while it fits
---@field scroll_visible number  what the bar's thumb stands for: the view's width ...
---@field scroll_total number    ... of the pieces' and the "+"'s
---@field mark_left Rect|nil   the scroll marks' slots at the strip's ends; nil while it fits
---@field mark_right Rect|nil
---@field clipped_left boolean   pieces are scrolled out past the strip's left end
---@field clipped_right boolean
---@field chips Rect[]         the chip slot above each piece (x, y only matter)
---@field strip Rect           the dark strip behind the preview, edge to edge
---@field plus TextChainPiece
---@field bracket Rect         under the selected piece: its ticks and bottom line
---@field elbow_y number       where the trunk turns toward the centre column
---@field centre_x number      the trunk's column: the centre column's middle, not the panel's
---@field trunk_bottom number  where the trunk stops, above the content stack
---@field visibility_label TextChainSideLabel  the name, beside the mode and level with it
---@field visibility_mode Rect   on the centre column while the mode has no controls
---@field visibility Rect        the centre column's "Visible if" stack
---@field visibility_plate Rect  the body-coloured plate under the mode and its controls
---@field hide_zero Rect         Hide when zero, on the "Visible if" row, right of the column
---@field content Rect         the centre column's content stack: its last control ends at y + h
---@field main_y number        the main row's control line
---@field prefix Rect
---@field suffix Rect
---@field separator Rect
---@field move_left Rect
---@field move_right Rect
---@field delete Rect          the trash button, above move_right and right-aligned with it
---@field decimals Rect|nil    under the content stack's last control, on its column; nil when hidden
---@field secondary Rect       the styles strip its controls are packed into, from the prefix's x
---@field secondary_label_y number

---@field items FormItem[]|nil
---@field labels StackLabel[]|nil
---@field piece_info TextChainPieceInfo[]|nil
---@field selected integer|nil       position of the selected piece
---@field preview_size number|nil    the preview's font size
---@field scroll_view ScrollView|nil
---@field read_only boolean|nil
---@field can_add boolean|nil
---@field can_remove boolean|nil
---@field can_move_left boolean|nil
---@field can_move_right boolean|nil

local SCROLL_BAR, MARK_LEFT, MARK_RIGHT, DECIMALS = rect(), rect(), rect(), rect()

---@type TextChainGeometry
local L = {
	frame = rect(),
	pieces = {},
	chips = {},
	strip = rect(),
	plus = rect(),
	scroll_max = 0,
	scroll_visible = 0,
	scroll_total = 0,
	clipped_left = false,
	clipped_right = false,
	bracket = rect(),
	elbow_y = 0,
	centre_x = 0,
	trunk_bottom = 0,
	visibility_label = rect(),
	visibility_mode = rect(),
	visibility = rect(),
	visibility_plate = rect(),
	hide_zero = rect(),
	content = rect(),
	main_y = 0,
	prefix = rect(),
	suffix = rect(),
	separator = rect(),
	move_left = rect(),
	move_right = rect(),
	delete = rect(),
	secondary = rect(),
	secondary_label_y = 0,
}

---@param x number
---@param y number
---@param w number
---@param piece_widths number[]  each piece's text width, in chain order
---@param selected integer       index into `piece_widths`
---@param visibility_rows integer  the "Visible if" mode's controls; 0 for Always Visible
---@param content_h number       the content stack's own height
---@param scroll number          the preview's scroll, px; only read when the pieces overflow
---@param decimals_shown boolean|nil  the segment has a Decimals control to place
---@return TextChainGeometry
function TextChainLayout.layout(x, y, w, piece_widths, selected, visibility_rows, content_h, scroll, decimals_shown)
	local content_x = x + PAD
	local content_w = w - PAD * 2

	local column_x = x + w - PAD - MOVE_W - MOVE_RIGHT_GAP - SEPARATOR_W - CELL_GAP - AFFIX_W - CELL_GAP - COLUMN_W
	L.centre_x = column_x + floor(COLUMN_W * 0.5)

	local strip_y = y + TITLE_H
	local chip_y = strip_y + STRIP_PAD
	local piece_y = chip_y + CHIP_H + CHIP_GAP

	local piece_count = #piece_widths
	local total = PLUS_GAP + PLUS_W
	for i = 1, piece_count do
		total = total + piece_widths[i]
	end

	local view_w, scroll_max = TextChainLayout.preview_view(w, total)

	local view_x = content_x + floor((content_w - view_w) * 0.5)
	local right = view_x + view_w
	local piece_x = view_x + floor((view_w - total) * 0.5)
	local scrolls = scroll_max > 0
	if scrolls then
		piece_x = view_x - math.min(scroll, scroll_max)
		set(MARK_LEFT, content_x, piece_y, SCROLL_MARK_W, PIECE_H)
		set(MARK_RIGHT, content_x + content_w - SCROLL_MARK_W, piece_y, SCROLL_MARK_W, PIECE_H)
	end
	L.mark_left = scrolls and MARK_LEFT or nil
	L.mark_right = scrolls and MARK_RIGHT or nil
	local pieces, chips = L.pieces, L.chips
	for i = 1, piece_count do
		local piece_w = piece_widths[i]
		set(at(pieces, i), piece_x, piece_y, piece_w, PIECE_H).culled = piece_x < view_x or piece_x + piece_w > right
		set(at(chips, i), piece_x, chip_y, piece_w, CHIP_H)
		piece_x = piece_x + piece_w
	end
	trim(pieces, piece_count)
	trim(chips, piece_count)
	local plus = set(L.plus, piece_x + PLUS_GAP, piece_y + floor((PIECE_H - PLUS_W) * 0.5), PLUS_W, PLUS_W)
	plus.culled = plus.x < view_x or plus.x + PLUS_W > right

	local picked = pieces[selected] or pieces[1]
	local bracket = set(L.bracket, picked.x, piece_y + PIECE_H + BRACKET_GAP, picked.w, BRACKET_H)
	if picked.culled then

		bracket.x = math.max(view_x, math.min(right, floor(picked.x + picked.w * 0.5)))
		bracket.w = 0
	end
	local elbow_y = bracket.y + BRACKET_H + TRUNK_H

	local strip = set(L.strip, x - 1, strip_y, w + 2, bracket.y + BRACKET_H + STRIP_PAD - strip_y)

	if scrolls then
		set(SCROLL_BAR, strip.x, strip.y + strip.h - SCROLL_BAR_H, strip.w, SCROLL_BAR_H)
	end
	L.scroll_bar = scrolls and SCROLL_BAR or nil

	local cy = elbow_y + ZONE_GAP

	local always = visibility_rows == 0
	local mode_x = always and column_x or (column_x - CELL_GAP - MODE_W)
	set(L.visibility_mode, mode_x, cy, always and COLUMN_W or MODE_W, PANEL.FIELD_H)
	set(L.visibility_label, mode_x - SIDE_LABEL_GAP - VISIBILITY_LABEL_W, cy, VISIBILITY_LABEL_W, PANEL.FIELD_H)
	local visibility_h = PANEL.FIELD_H + math.max(0, visibility_rows - 1) * (PANEL.FIELD_H + STACK_GAP)
	set(L.visibility, column_x, cy, COLUMN_W, visibility_h)

	set(
		L.visibility_plate,
		mode_x - PLATE_PAD,
		cy - PLATE_PAD,
		column_x + COLUMN_W - mode_x + PLATE_PAD * 2,
		visibility_h + PLATE_PAD * 2
	)

	set(L.hide_zero, column_x + COLUMN_W + CELL_GAP, cy, TextChainLayout.HIDE_ZERO_W, PANEL.FIELD_H)
	cy = cy + visibility_h + ZONE_GAP

	set(L.content, column_x, cy, COLUMN_W, content_h)
	L.trunk_bottom = cy
	local main_y = cy + content_h - PANEL.FIELD_H
	local prefix = set(L.prefix, column_x - CELL_GAP - AFFIX_W, main_y, AFFIX_W, PANEL.FIELD_H)

	set(L.move_left, content_x, main_y, MOVE_W, PANEL.FIELD_H)
	local suffix = set(L.suffix, column_x + COLUMN_W + CELL_GAP, main_y, AFFIX_W, PANEL.FIELD_H)
	local separator = set(L.separator, suffix.x + AFFIX_W + CELL_GAP, main_y, SEPARATOR_W, PANEL.FIELD_H)

	local move_right = set(L.move_right, separator.x + SEPARATOR_W + MOVE_RIGHT_GAP, main_y, MOVE_W, PANEL.FIELD_H)

	set(
		L.delete,
		move_right.x + MOVE_W - TextChainLayout.DELETE_W,
		main_y - PANEL.FIELD_LABEL_H - STACK_GAP - PANEL.FIELD_H - DELETE_LIFT,
		TextChainLayout.DELETE_W,
		PANEL.FIELD_H
	)
	cy = main_y + PANEL.FIELD_H

	if decimals_shown then
		cy = cy + STACK_GAP + PANEL.FIELD_LABEL_H
		set(DECIMALS, column_x, cy, COLUMN_W, PANEL.FIELD_H)
		cy = cy + PANEL.FIELD_H
	end
	L.decimals = decimals_shown and DECIMALS or nil
	cy = cy + STYLES_GAP

	L.secondary_label_y = cy
	cy = cy + PANEL.FIELD_LABEL_H
	set(L.secondary, prefix.x, cy, content_x + content_w - prefix.x, PANEL.FIELD_H)
	cy = cy + PANEL.FIELD_H + PAD

	set(L.frame, x, y, w, cy - y)
	L.scroll_max = scroll_max
	L.scroll_visible = view_w
	L.scroll_total = total
	L.clipped_left = scrolls and pieces[1].culled
	L.clipped_right = scrolls and plus.culled
	L.elbow_y = elbow_y
	L.main_y = main_y
	return L
end

mod.hud_studio_text_chain_layout = TextChainLayout

return TextChainLayout
