
local mod = get_mod("hud_studio")

if mod.hud_studio_property_card_component then
	return mod.hud_studio_property_card_component
end

local C = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants")
local Band = mod:core(mod.hud_studio_layout_band, "hud/editor/elements/layout/band")
local CursorState = mod:core(mod.hud_studio_cursor_state, "hud/editor/input/cursor_state")
local EditorIcons = mod:core(mod.hud_studio_editor_icons, "hud/editor/elements/icon/editor_icons")

local PANEL = C.PANEL

local COLOR = {
	TITLE_BAR = { 255, 64, 64, 64 }, 
	TITLE_BAR_HOVER = { 255, 52, 52, 52 }, 
	TITLE_TEXT = { 255, 230, 230, 242 },
	TREE = { 255, 120, 120, 120 }, 
}

local MARGIN = 2 
local TITLE_H = 22
local TITLE_SIZE = 12
local TITLE_FONT = mod.dl.fonts.validated("proxima_nova_bold")
local PAD = 12
local MEMBER_INSET = 2 
local LABEL_GAP = 6 
local ICON_SLOT_W = 16
local ROW_H = PANEL.FIELD_LABEL_H + LABEL_GAP + PANEL.FIELD_H 
local ROW_GAP = 8 
local COL_GAP = PANEL.COL_GAP 
local INDENT_STEP = 30 
local INDENT_STEM = 8 
local ELBOW_GAP = 3 
local EDGE_CLIP = 0.8 
local MEMBER_Z = 3

local PropertyCard = {}

PropertyCard.MEMBER_Z = MEMBER_Z

PropertyCard.TREE_COLOR = COLOR.TREE
PropertyCard.SKELETON_TREE_COLOR = { 100, COLOR.TREE[2], COLOR.TREE[3], COLOR.TREE[4] }

PropertyCard.MARGIN = MARGIN
PropertyCard.PAD = PAD

PropertyCard.LABEL_GAP = LABEL_GAP
PropertyCard.ROW_GAP = ROW_GAP
PropertyCard.INDENT_STEM = INDENT_STEM
PropertyCard.ELBOW_GAP = ELBOW_GAP

PropertyCard.BAR_HEIGHT = MARGIN + TITLE_H

PropertyCard.COLUMNS_HEIGHT = PAD + ROW_H

PropertyCard.EDGE_UV = mod.dl.uv.clip_left(EDGE_CLIP)

PropertyCard.EDGE_UV_LEFT = mod.dl.uv.clip_right(EDGE_CLIP)

PropertyCard.BAR_DROPDOWN_OPTS = {
	styles = {
		backing = { neutral = { color = { 0, 0, 0, 0 } } },
		outline = { neutral = false },
		arrow = { neutral = { color = { 0, 0, 0, 0 } } },
	},
}

local BAND = {}

local ROW_BAND = {}

---@return FieldBoxParts
local function box_parts(x, y, w, h)
	return { box = { x = x, y = y, w = w, h = h } }
end

function PropertyCard.bar(x, y, w, gap)
	Band.reset(BAND, x, w, PAD, gap or PAD)
	return { x = x, y = y + MARGIN, w = w, h = TITLE_H }
end

local function bar_item(bar, ctrl, x, width, parts)
	local y, h = bar.y + MEMBER_INSET, bar.h - MEMBER_INSET * 2
	return {
		ctrl = ctrl,
		unit = bar,
		label_rect = { x = x, y = y, w = width, h = 0 },
		parts = (parts or box_parts)(x, y, width, h),
	}
end

function PropertyCard.bar_member(bar, ctrl, width, parts)
	return bar_item(bar, ctrl, Band.right(BAND, width), width, parts)
end

function PropertyCard.fold_icon(folded)
	return folded and EditorIcons.draw_fold_closed_icon or EditorIcons.draw_fold_open_icon
end

function PropertyCard.bar_test(d, id, bar, z)
	local hovered, _, _, pressed = CursorState.test(d, id, bar.x, bar.y, bar.w, bar.h, z + 2)
	return hovered, pressed
end

function PropertyCard.bar_title(bar)
	local x, w = Band.rest(BAND)
	return { x = x, y = bar.y, w = w, h = bar.h }
end

function PropertyCard.draw_bar(d, bar, title, text, z, icon, uv, hovered)
	d:rect_rounded(bar.x, bar.y, z + 2, bar.w, bar.h, hovered and COLOR.TITLE_BAR_HOVER or COLOR.TITLE_BAR, uv)
	local text_x = title.x
	if icon then
		icon(d, text_x, title.y, z + 3, ICON_SLOT_W, title.h, COLOR.TITLE_TEXT, nil, "left")
		text_x = text_x + ICON_SLOT_W
	end
	d:text_left(
		text,
		TITLE_SIZE,
		text_x,
		title.y,
		z + 3,
		title.x + title.w - text_x,
		title.h,
		COLOR.TITLE_TEXT,
		TITLE_FONT
	)
	return z + MEMBER_Z
end

function PropertyCard.shown(box, top, bottom)
	return not top or (box.y >= top and box.y + box.h <= bottom)
end

function PropertyCard.stroke(d, x, y, z, w, h, color, top, bottom)
	if top then
		local cut_bottom = math.min(y + h, bottom)
		y = math.max(y, top)
		h = cut_bottom - y
		if h <= 0 then
			return
		end
	end
	d:rect(x, y, z, w, h, color)
end

local function lay_row(items, x, y, w, members, parts_of, unlabelled)
	local count = #members
	local first_x = nil
	Band.reset(ROW_BAND, x, w, 0, COL_GAP)

	local total = nil
	for i = 1, count do
		if members[i].weight then
			total = 0
			for k = 1, count do
				total = total + (members[k].weight or 1)
			end
			break
		end
	end
	local label_h = unlabelled and 0 or PANEL.FIELD_LABEL_H
	local control_y = y + (unlabelled and 0 or PANEL.FIELD_LABEL_H + LABEL_GAP)
	local unit = { y = y, h = control_y - y + PANEL.FIELD_H }
	local before = 0
	for i = 1, count do
		local member = members[i]
		local weight = member.weight or 1
		if not (member.hidden and member.hidden()) then
			local column_x, column_w
			if total then
				column_x, column_w = Band.share(x, w, count, COL_GAP, i, before, weight, total)
			else
				column_x, column_w = Band.col(x, w, count, COL_GAP, i)
			end
			local next_member = members[i + 1]
			if member.absorb_hidden_next and next_member and next_member.hidden and next_member.hidden() then
				local next_x, next_w
				if total then
					next_x, next_w =
						Band.share(x, w, count, COL_GAP, i + 1, before + weight, next_member.weight or 1, total)
				else
					next_x, next_w = Band.col(x, w, count, COL_GAP, i + 1)
				end
				column_w = next_x + next_w - column_x
			end
			local prev_member = members[i - 1]
			if member.absorb_hidden_prev and prev_member and prev_member.hidden and prev_member.hidden() then
				local prev_weight = prev_member.weight or 1
				local prev_x
				if total then
					prev_x = Band.share(x, w, count, COL_GAP, i - 1, before - prev_weight, prev_weight, total)
				else
					prev_x = Band.col(x, w, count, COL_GAP, i - 1)
				end
				column_x, column_w = prev_x, column_x + column_w - prev_x
			end
			if member.width then
				local packed_x = member.pack_left and Band.left(ROW_BAND, member.width)
					or Band.right(ROW_BAND, member.width)
				column_x, column_w = packed_x, member.width
			end
			first_x = first_x or column_x
			local label_x = column_x + (member.icon and ICON_SLOT_W or 0)
			items[#items + 1] = {
				ctrl = member,
				unit = unit,
				label = member.label,
				label_rect = { x = label_x, y = y, w = column_x + column_w - label_x, h = label_h },
				icon_rect = { x = column_x, y = y, w = ICON_SLOT_W, h = label_h },

				ctrl_rect = { x = column_x, y = control_y, w = column_w, h = PANEL.FIELD_H },
				parts = parts_of(member, column_x, control_y, column_w, PANEL.FIELD_H),
			}
		end
		before = before + weight
	end
	return first_x
end

function PropertyCard.columns(bar, members, parts_of)
	local columns = {}
	lay_row(columns, bar.x + PAD, bar.y + bar.h + PAD, bar.w - PAD * 2, members, parts_of)
	return columns
end

---@param row FormControl[]
---@return boolean
local function row_shown(row)
	return not (row.hidden and row.hidden())
end

---@param row FormControl[]
---@return number
local function row_height(row)
	return row.unlabelled and PANEL.FIELD_H or ROW_H
end

function PropertyCard.rows(bar, rows, parts_of)
	local columns, elbows = {}, {}
	local y = bar.y + bar.h + PAD

	local opened_bottom, opened_x = {}, {}
	local level_above = nil
	local root_bottom, root_x = nil, nil
	for i = 1, #rows do
		local row = rows[i]
		if row_shown(row) then
			local level = row.indent or 0
			local indent = level * INDENT_STEP + (row.inset or 0)
			local hung_off = nil
			if row.hang then
				for c = #columns, 1, -1 do
					if columns[c].ctrl == row.hang then
						hung_off = columns[c].ctrl_rect
						break
					end
				end
			end
			if hung_off then
				indent = hung_off.x - (bar.x + PAD) + INDENT_STEP + (row.inset or 0)
			end
			local row_x = bar.x + PAD + indent
			local first_x = lay_row(columns, row_x, y, bar.w - PAD * 2 - indent, row, parts_of, row.unlabelled) or row_x
			if row.gutter then
				local gutter_w = #row.gutter * PANEL.FIELD_H
				local gutter_x = row_x + INDENT_STEM - ELBOW_GAP - gutter_w - 10
				lay_row(columns, gutter_x, y, gutter_w, row.gutter, parts_of, row.unlabelled)
			end
			local height = row_height(row)
			local control_top = y + height - PANEL.FIELD_H
			local control_middle = control_top + PANEL.FIELD_H / 2
			local deeper = level_above ~= nil and level > level_above
			if row.trunk and root_bottom then
				local stem_x = root_x + INDENT_STEM
				elbows[#elbows + 1] = { x = stem_x, y = root_bottom, h = control_top - root_bottom, w = 0 }
			elseif hung_off then
				local stem_x = hung_off.x + INDENT_STEM
				local top = hung_off.y + hung_off.h
				elbows[#elbows + 1] =
					{ x = stem_x, y = top, h = control_middle - top, w = first_x - ELBOW_GAP - stem_x }
			elseif (deeper or (row.branch and level > 0)) and opened_bottom[level - 1] then
				local stem_x = opened_x[level - 1] + INDENT_STEM + (row.stem_inset or 0)
				local top = opened_bottom[level - 1]
				elbows[#elbows + 1] =
					{ x = stem_x, y = top, h = control_middle - top, w = first_x - ELBOW_GAP - stem_x }
			end
			if not hung_off then
				if level ~= level_above or row.branch then
					opened_bottom[level], opened_x[level] = y + height, row_x
				end
				root_bottom, root_x = root_bottom or y + height, root_x or row_x
				level_above = level
			end
			y = y + height + ROW_GAP
		end
	end
	return columns, elbows
end

function PropertyCard.draw_elbows(d, elbows, z, top, bottom)
	for i = 1, #elbows do
		local elbow = elbows[i]
		PropertyCard.stroke(d, elbow.x, elbow.y, z, 1, elbow.h, COLOR.TREE, top, bottom)
		if elbow.w > 0 then
			PropertyCard.stroke(d, elbow.x, elbow.y + elbow.h, z, elbow.w, 1, COLOR.TREE, top, bottom)
		end
	end
end

function PropertyCard.rows_height(rows)
	local shown, height = 0, 0
	for i = 1, #rows do
		if row_shown(rows[i]) then
			shown = shown + 1
			height = height + row_height(rows[i])
		end
	end
	if shown == 0 then
		return 0
	end
	return PAD + height + (shown - 1) * ROW_GAP
end

function PropertyCard.draw_column_icons(d, columns, z)
	for i = 1, #columns do
		local icon = columns[i].ctrl.icon
		if icon then
			local slot = columns[i].icon_rect
			icon(d, slot.x, slot.y, z, slot.w, slot.h, COLOR.TITLE_TEXT, nil, "left")
		end
	end
end

mod.hud_studio_property_card_component = PropertyCard

return PropertyCard
