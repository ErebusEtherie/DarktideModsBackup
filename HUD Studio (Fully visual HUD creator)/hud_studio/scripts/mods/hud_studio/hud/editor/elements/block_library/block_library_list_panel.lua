---@class mod: DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_block_library_list_panel then
	return mod.hud_studio_block_library_list_panel
end

local CursorState = mod:core(mod.hud_studio_cursor_state, "hud/editor/input/cursor_state")
local TextMetrics = mod:core(mod.hud_studio_text_metrics, "hud/editor/input/text/text_metrics")
local Chip = mod:core(mod.hud_studio_chip_component, "hud/editor/elements/chip/chip")
local Styles = mod:core(mod.hud_studio_block_library_styles, "hud/editor/elements/block_library/block_library_styles")
local StatusChips =
	mod:core(mod.hud_studio_block_library_status_chips, "hud/editor/elements/block_library/block_library_status_chips")

local CELL_FONT_SIZE = Styles.CELL_FONT_SIZE
local BODY_FONT = Styles.BODY_FONT
local COLOR = Styles.COLOR
local CELL_PAD = Styles.CELL_PAD

---@class BlockLibraryListPanel
local ListPanel = {}

local ROW_IDS = {}
local function row_id(i)
	local id = ROW_IDS[i]
	if not id then
		id = "lib_cell/" .. i
		ROW_IDS[i] = id
	end
	return id
end

local HEADING_RULE_GAP = 10

---@param d Draw
---@param z number
---@param entries LibraryEntries
---@param ctx LibraryPanelView
function ListPanel.draw(d, z, entries, ctx)
	local body_z = z + 1
	local text_z = z + 2
	local base = ctx.scroll_view.scroll
	local cell_count = #entries.cells
	for s = 1, cell_count do
		local r = entries.cells[s]
		local entry = ctx.entries[base + s]
		if entry and entry.heading then

			local text_w = TextMetrics.measure(d.ui_renderer, entry.heading)
			local rule_w = math.floor((r.w - text_w) / 2) - HEADING_RULE_GAP
			local rule_y = r.y + math.floor(r.h / 2)
			d:text_center(entry.heading, CELL_FONT_SIZE, r.x, r.y, text_z, r.w, r.h, COLOR.SUBHEADING_TEXT, BODY_FONT)
			if rule_w > 0 then
				d:rect(r.x, rule_y, body_z, rule_w, 1, COLOR.ENTRY_RULE)
				d:rect(r.x + r.w - rule_w, rule_y, body_z, rule_w, 1, COLOR.ENTRY_RULE)
			end
		elseif entry then
			local selected = ctx.selected_id == entry.id
			local hovered, _, _, pressed = CursorState.test(d, row_id(s), r.x, r.y, r.w, r.h, body_z)
			if pressed then

				if ctx.organising then
					ctx.on_drag_entry(entry)
				else
					ctx.on_select_entry(entry)
				end
			end
			hovered = hovered or ctx.dragging_id == entry.id
			local bg = (selected and COLOR.ENTRY_SELECTED) or (hovered and COLOR.ENTRY_HOVER) or nil
			if bg then
				d:rect(r.x, r.y, body_z, r.w, r.h + 1, bg)
			end
			local chip_y = r.y + math.floor((r.h - Chip.H) / 2)
			local chip_w = StatusChips.draw(d, entry, r.x + r.w - CELL_PAD, chip_y, text_z)
			d:text_left_fit(
				entry.label,
				CELL_FONT_SIZE,
				r.x + CELL_PAD,
				r.y,
				text_z,
				r.w - CELL_PAD * 2 - chip_w,
				r.h,
				COLOR.ROW_TEXT,
				BODY_FONT,
				nil,
				4
			)

			local next_row = ctx.entries[base + s + 1]
			if not (next_row and next_row.heading) then
				d:rect(r.x, r.y + r.h + 1, body_z, r.w, 1, COLOR.ENTRY_RULE)
			end
		end
	end
end

mod.hud_studio_block_library_list_panel = ListPanel

return ListPanel
