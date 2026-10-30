---@class mod: DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_block_library_tiles_panel then
	return mod.hud_studio_block_library_tiles_panel
end

local CursorState = mod:core(mod.hud_studio_cursor_state, "hud/editor/input/cursor_state")
local Button = mod:core(mod.hud_studio_button_component, "hud/editor/elements/button/button")
local Tooltip = mod:core(mod.hud_studio_tooltip_component, "hud/editor/elements/tooltip/tooltip")
local Chip = mod:core(mod.hud_studio_chip_component, "hud/editor/elements/chip/chip")
local CompositeMaterial = mod:core(mod.hud_studio_composite_material, "blocks/composite_material")
local Band = mod:core(mod.hud_studio_layout_band, "hud/editor/elements/layout/band")
local Layout = mod:core(mod.hud_studio_block_library_layout, "hud/editor/elements/block_library/block_library_layout")
local Styles = mod:core(mod.hud_studio_block_library_styles, "hud/editor/elements/block_library/block_library_styles")
local Captions =
	mod:core(mod.hud_studio_block_library_captions, "hud/editor/elements/block_library/block_library_captions")
local StatusChips =
	mod:core(mod.hud_studio_block_library_status_chips, "hud/editor/elements/block_library/block_library_status_chips")

local icons = mod.dl.icons.icons

local TILE_FONT_SIZE = Styles.TILE_FONT_SIZE
local BODY_FONT = Styles.BODY_FONT
local COLOR = Styles.COLOR
local CELL_PAD = Styles.CELL_PAD
local TILE_BIND_STYLES = Styles.TILE_BIND_STYLES
local TILE_BIND_STYLES_SELECTED = Styles.TILE_BIND_STYLES_SELECTED
local TILE_ADD_STYLES = Styles.TILE_ADD_STYLES

---@class BlockLibraryTilesPanel
local TilesPanel = {}

local TILE_IDS = {}
local TILE_ADD_IDS = {}
local TILE_BIND_IDS = {}
local function tile_id(i)
	local id = TILE_IDS[i]
	if not id then
		id = "lib_tile/" .. i
		TILE_IDS[i] = id
		TILE_ADD_IDS[i] = id .. "/add"
		TILE_BIND_IDS[i] = {}
	end
	return id
end
local function tile_bind_id(tile, i)
	local ids = TILE_BIND_IDS[tile]
	local id = ids[i]
	if not id then
		id = TILE_IDS[tile] .. "/bind/" .. i
		ids[i] = id
	end
	return id
end

local TILE_BIND_GAP = 2
local TILE_IMAGE_PAD = 6 
local TILE_EMPTY_ICON_SIZE = 48
local TILE_BUTTON_SLIDE = 6

---@param d Draw
---@param z number
---@param er LibraryEntries
---@param ctx LibraryPanelView
function TilesPanel.draw(d, z, er, ctx)
	local body_z, image_z, text_z = z + 1, z + 2, z + 3
	local reveal_h = Layout.TILE_REVEAL_H
	local full_alpha = d:alpha()
	local list = ctx.grid_entries
	local base = ctx.scroll_view.scroll * Layout.GRID_COLUMNS
	for s = 1, #er.tiles do
		local entry = list[base + s]
		if not entry then
			break
		end
		local tile = er.tiles[s]
		local b, image = tile.bounds, tile.image
		local selected = ctx.selected_id == entry.id

		local claim_z = ctx.organising and text_z + 1 or body_z
		local hovered, _, _, pressed = CursorState.test(d, tile_id(s), b.x, b.y, b.w, b.h, claim_z)
		if pressed then
			if ctx.organising then
				ctx.on_drag_entry(entry)
			else
				ctx.on_select_entry(entry)
			end
		end
		hovered = hovered or ctx.dragging_id == entry.id

		local open = (entry.id == ctx.anim_id and ctx.anim_progress)
			or (entry.id == ctx.anim_prev and 1 - ctx.anim_progress)
			or 0
		open = open * open * (3 - 2 * open)
		local drop = math.floor(reveal_h * (1 - open) + 0.5)

		local top_h = image.h + drop
		local bottom_y = b.y + top_h
		local bottom_h = b.h - top_h
		local bottom = (selected or hovered) and COLOR.TILE_BOTTOM_HOVER or COLOR.TILE_BOTTOM
		d:drop_shadow(b.x, b.y, body_z - 1, b.w, b.h, 50, "light")
		d:rect_rounded(b.x, b.y, body_z, b.w, b.h, COLOR.TILE_TOP)
		d:rect_rounded(b.x, bottom_y, image_z, b.w, bottom_h, bottom)
		d:rect(b.x, bottom_y, image_z, b.w, bottom_h, bottom)

		local pic_x, pic_y = image.x + TILE_IMAGE_PAD, image.y + TILE_IMAGE_PAD
		local pic_w, pic_h = image.w - TILE_IMAGE_PAD * 2, top_h - TILE_IMAGE_PAD * 2
		local reference, image_w, image_h = ctx.tile_preview(entry)
		local material = reference and image_w and CompositeMaterial.drawable(reference, d.ui_renderer)
		if material and pic_w > 0 and pic_h > 0 then
			local scale = math.min(pic_w / image_w, pic_h / image_h)
			local fit_w, fit_h = math.floor(image_w * scale), math.floor(image_h * scale)
			local fit_x = pic_x + math.floor((pic_w - fit_w) / 2)
			local fit_y = pic_y + math.floor((pic_h - fit_h) / 2)
			d:texture(material, fit_x, fit_y, image_z, fit_w, fit_h)
		else
			d:text_center(icons.rank, TILE_EMPTY_ICON_SIZE, image.x, image.y, image_z, image.w, top_h, COLOR.EMPTY_ICON)
		end
		StatusChips.draw(d, entry, image.x + image.w - CELL_PAD, image.y + CELL_PAD, text_z)

		local title = tile.title
		d:text_left_fit(
			entry.label,
			TILE_FONT_SIZE,
			title.x,
			title.y + drop,
			text_z,
			title.w,
			title.h,
			COLOR.ROW_TEXT,
			BODY_FONT,
			nil,
			4
		)

		local tags = tile.tags
		local tag_x, tags_right = tags.x, tags.x + tags.w
		for i = 1, #entry.tags do
			local tag = entry.tags[i]
			local w = Chip.width(d, tag)
			if tag_x + w > tags_right then
				break
			end
			Chip.draw(d, tag, tag_x, tags.y + drop, text_z, Chip.COLOR.DISABLED, w)
			tag_x = tag_x + w + Chip.GAP
		end

		local derived = ctx.tile_binds(entry)
		local options = derived and derived.bind_options
		local rise = math.floor(TILE_BUTTON_SLIDE * (1 - open) + 0.5)
		d:set_alpha(full_alpha * open)

		if open > 0 and options then
			local bound = selected and ctx.bind_to or derived.bind_from
			local binds = tile.binds
			for i = 1, #options do
				local slot = options[i]
				local bind_x, bind_w = Band.col(binds.x, binds.w, #options, TILE_BIND_GAP, i)
				local face = Captions.tile_face(slot)
				Button.draw(d, tile_bind_id(s, i), bind_x, binds.y + rise, text_z, bind_w, binds.h, face, {
					shape = "round",
					tooltip = slot == "player_spectated" and Tooltip.loc("lib_bind_spectated_tooltip")
						or Tooltip.loc("lib_bind_tooltip"),
					disabled = derived.bind_from == nil,
					styles = bound == slot and TILE_BIND_STYLES_SELECTED or TILE_BIND_STYLES,
					on_click = function()
						ctx.on_tile_bind(entry, slot)
					end,
				})
			end
		end

		if open > 0 then
			local add = tile.add
			local add_face = derived and derived.is_folder and mod:localize("lib_add_folder_to_canvas")
				or mod:localize("lib_add_to_canvas")
			Button.draw(d, TILE_ADD_IDS[s], add.x, add.y + rise, text_z, add.w, add.h, add_face, {
				shape = "round",
				tooltip = Tooltip.loc("lib_add_tooltip"),
				disabled = derived == nil,
				on_click = function()
					ctx.on_tile_add(entry)
				end,
				styles = TILE_ADD_STYLES,
			})
		end
		d:set_alpha(full_alpha)
	end
end

mod.hud_studio_block_library_tiles_panel = TilesPanel

return TilesPanel
