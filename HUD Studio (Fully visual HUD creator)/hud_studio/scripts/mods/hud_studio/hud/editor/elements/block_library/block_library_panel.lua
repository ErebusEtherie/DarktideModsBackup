---@class mod: DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_block_library_panel_component then
	return mod.hud_studio_block_library_panel_component
end

local PanelHeader = mod:core(mod.hud_studio_panel_header_component, "hud/editor/elements/panel/panel_header")
local PanelBody = mod:core(mod.hud_studio_panel_body_component, "hud/editor/elements/panel/panel_body")
local Scroll = mod:core(mod.hud_studio_scroll, "hud/editor/input/scroll")
local TextInput = mod:core(mod.hud_studio_text_input_component, "hud/editor/elements/field/text_input")
local Button = mod:core(mod.hud_studio_button_component, "hud/editor/elements/button/button")
local Dropdown = mod:core(mod.hud_studio_dropdown_component, "hud/editor/elements/field/dropdown")
local Chip = mod:core(mod.hud_studio_chip_component, "hud/editor/elements/chip/chip")
local CloseButton = mod:core(mod.hud_studio_close_button_component, "hud/editor/elements/button/close_button")
local Styles = mod:core(mod.hud_studio_block_library_styles, "hud/editor/elements/block_library/block_library_styles")
local ListPanel =
	mod:core(mod.hud_studio_block_library_list_panel, "hud/editor/elements/block_library/block_library_list_panel")
local TilesPanel =
	mod:core(mod.hud_studio_block_library_tiles_panel, "hud/editor/elements/block_library/block_library_tiles_panel")
local SidebarPanel = mod:core(
	mod.hud_studio_block_library_sidebar_panel,
	"hud/editor/elements/block_library/block_library_sidebar_panel"
)
local BannerPanel =
	mod:core(mod.hud_studio_block_library_banner_panel, "hud/editor/elements/block_library/block_library_banner_panel")
local DetailsPanel = mod:core(
	mod.hud_studio_block_library_details_panel,
	"hud/editor/elements/block_library/block_library_details_panel"
)

local COLOR = Styles.COLOR
local CONTROL_STYLES = Styles.CONTROL_STYLES
local TOGGLE_OFF_STYLES = Styles.TOGGLE_OFF_STYLES
local TOGGLE_ON_STYLES = Styles.TOGGLE_ON_STYLES
local INPUT_STYLES = Styles.INPUT_STYLES
local DROPDOWN_STYLES = Styles.DROPDOWN_STYLES

---@class BlockLibraryPanel
local BlockLibraryPanel = {}

local POPUP_Z_OFFSET = 20 
local SIDEBAR_Z = 12

---@param d Draw
---@param panel EditorPanel
---@param z number
---@param lay LibraryLayout
---@param dragging boolean   this panel is being title-dragged
---@param ctx LibraryPanelView

function BlockLibraryPanel.draw(d, panel, z, lay, dragging, ctx)
	PanelBody.draw(d, panel, lay.frame.h, z, {
		color = COLOR.PANEL_BG_DARKER,
	})

	if d.left_pressed and d.hot_id_prev == panel then
		ctx.on_press_background()
	end

	local entries_bg_z = z + 1
	local body_z = z + 2
	local text_z = z + 3

	local entries, details = lay.entries, lay.details

	Scroll.claim(d, ctx.scroll_view, lay.frame.x, lay.frame.y, lay.frame.w, lay.frame.h, body_z)

	d:rect(details.bounds.x, details.bounds.y, z + 10, 1, details.bounds.h, COLOR.RULE)
	do
		local r = lay.entries.bounds
		d:rect(r.x, r.y, entries_bg_z, r.w, r.h, COLOR.ENTRIES_BG)
	end

	if entries.header.shown and ctx.header then
		BannerPanel.draw(d, entries_bg_z + 1, entries.header, ctx.header, ctx)
	end

	local rule = entries.filter.rule
	d:rect(rule.x, rule.y, body_z, rule.w, rule.h, COLOR.FILTER_RULE)
	local sidebar_r = entries.filter.sidebar
	Button.draw(d, "lib_sidebar", sidebar_r.x, sidebar_r.y, body_z, sidebar_r.w, sidebar_r.h, ctx.sidebar_caption, {
		styles = CONTROL_STYLES,
		on_mousedown = function()
			ctx.on_toggle_sidebar(d)
		end,
	})
	local search_pressed = TextInput.draw(d, ctx.search_ctrl, entries.filter.search, ctx.search_focused, body_z, {
		id = ctx.search_ctrl.token,
		styles = INPUT_STYLES,
		placeholder = mod:localize("search_placeholder"),
	})
	if search_pressed then
		ctx.on_press_textbox(ctx.search_ctrl, entries.filter.search, d)
	end

	local tag_parts =
		Dropdown.parts(entries.filter.tag.x, entries.filter.tag.y, entries.filter.tag.w, entries.filter.tag.h)
	if
		Dropdown.draw(d, ctx.tag_ctrl, tag_parts, ctx.tag_open, body_z, {
			id = "lib_tag_filter",
			styles = DROPDOWN_STYLES,
		})
	then
		ctx.on_toggle_tag()
	end

	if ctx.active_tag then
		CloseButton.draw(d, entries.filter.clear_tag, body_z, {
			id = "lib_clear_tag",
			tooltip = { id = "lib_clear_tag" },
			on_click = ctx.on_clear_tag,
			styles = CONTROL_STYLES,
		})
	end

	ListPanel.draw(d, entries_bg_z + 1, entries, ctx)

	TilesPanel.draw(d, entries_bg_z + 1, entries, ctx)

	local chips_r = entries.chips
	if chips_r.h > 0 then
		local chip_x = chips_r.x
		if entries.header.shown and ctx.header then
			chip_x = BannerPanel.draw_chips(d, chip_x, chips_r.y, text_z, ctx.header)
		end
		if ctx.previews_disabled then
			Chip.draw(d, mod:localize("lib_chip_previews_disabled"), chip_x, chips_r.y, text_z, Chip.COLOR.OFF)
		end
	end

	local rows_r, grid_r = entries.mode_rows, entries.mode_grid
	Button.draw(d, "lib_mode_rows", rows_r.x, rows_r.y, body_z, rows_r.w, rows_r.h, ctx.mode_captions.rows, {
		styles = ctx.grid and TOGGLE_OFF_STYLES or TOGGLE_ON_STYLES,
		on_mousedown = ctx.on_set_rows,
	})
	Button.draw(d, "lib_mode_grid", grid_r.x, grid_r.y, body_z, grid_r.w, grid_r.h, ctx.mode_captions.grid, {
		styles = ctx.grid and TOGGLE_ON_STYLES or TOGGLE_OFF_STYLES,
		on_mousedown = ctx.on_set_grid,
	})

	if entries.max_scroll > 0 then
		local sb = entries.scrollbar
		Scroll.draw_bar(
			d,
			sb.x,
			sb.y,
			sb.w,
			sb.h,
			body_z,
			text_z,
			entries.visible_rows,
			entries.n_entries,
			ctx.scroll_view.scroll,
			entries.max_scroll,
			24
		)
	end

	DetailsPanel.draw(d, z, details, ctx)

	if ctx.sidebar_alpha > 0 then
		SidebarPanel.draw(d, z + SIDEBAR_Z, lay, ctx)
	end

	if ctx.tag_open and ctx.draw_tag_popup then
		ctx.draw_tag_popup(d, z + POPUP_Z_OFFSET)
	end

	PanelHeader.draw(d, panel, z, dragging, {
		title = ctx.title,
		close = { on_close_panel = ctx.on_close_panel },
		color = COLOR.PANEL_HEADER_BG,
		color_active = COLOR.PANEL_HEADER_BG_ACTIVE,
	})
end

mod.hud_studio_block_library_panel_component = BlockLibraryPanel

return BlockLibraryPanel
