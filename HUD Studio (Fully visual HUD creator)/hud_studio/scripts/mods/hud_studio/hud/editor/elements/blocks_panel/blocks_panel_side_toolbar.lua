
local mod = get_mod("hud_studio")

if mod.hud_studio_blocks_side_toolbar_component then
	return mod.hud_studio_blocks_side_toolbar_component
end
local SideToolbar = mod:core(mod.hud_studio_side_toolbar_component, "hud/editor/elements/panel/side_toolbar")
local Tooltip = mod:core(mod.hud_studio_tooltip_component, "hud/editor/elements/tooltip/tooltip")
local EditorIcons = mod:core(mod.hud_studio_editor_icons, "hud/editor/elements/icon/editor_icons")
local C = mod:core(mod.hud_studio_toolbar_constants, "hud/editor/elements/panel/toolbar_constants")

local ICON_STYLES = C.ICON_BUTTON_STYLES
local ICON_STYLES_OFF = C.ICON_BUTTON_STYLES_OFF

local STATE = SideToolbar.new({ id = "blk_side", open_key = "editor_side_toolbar_open", tab_h = C.L.TOOLBAR_H })

---@type SideToolbarItem
local IDE = {
	id = "blk_top_ide",
	opts = {
		shape = "round",
		styles = ICON_STYLES,

		tooltip = Tooltip.loc("toolbar_open_code_editor_tooltip"),
		icon = EditorIcons.draw_code_editor_icon,
	},
}
---@type SideToolbarItem
local DT = {
	id = "blk_top_dt",
	opts = {
		shape = "round",
		styles = ICON_STYLES,
		tooltip = Tooltip.loc("toolbar_open_dt_canvas"),
		icon = EditorIcons.draw_darktide_icon,
	},
}

---@type SideToolbarItem
local GRID = {
	id = "blk_top_grid",
	opts = {
		shape = "round",
		styles = ICON_STYLES,
		tooltip = Tooltip.loc("toolbar_open_darktide_grid"),
		icon = EditorIcons.draw_grid_icon,
	},
}
---@type SideToolbarItem
local RAW_NAMES = {
	id = "blk_show_raw_row_names",
	opts = { shape = "round", icon = EditorIcons.draw_raw_names_icon },
}
---@type SideToolbarItem
local IMPORT_EXPORT = {
	id = "blk_import_export",
	opts = {
		shape = "round",
		styles = ICON_STYLES,
		tooltip = Tooltip.loc("toolbar_import_export_tooltip"),
		icon = EditorIcons.draw_import_export_icon,
	},
}
local ITEMS = { DT, GRID, RAW_NAMES, IDE, IMPORT_EXPORT }

---@type BlocksSideToolbarCtx
local frame_ctx
local function toggle_raw_names()
	frame_ctx.on_toggle_raw_row_names(frame_ctx.show_raw_row_names ~= true)
end

local BlocksSideToolbar = {}

function BlocksSideToolbar.unfold()
	SideToolbar.unfold(STATE)
end

---@return SideToolbarLayout
function BlocksSideToolbar.layout(panel_x, panel_w, y)
	return SideToolbar.layout(STATE, panel_x, panel_w, y, ITEMS)
end

function BlocksSideToolbar.draw(d, panel, z, toolbar_y, ctx)
	frame_ctx = ctx
	local show_raw_row_names = ctx.show_raw_row_names == true

	IDE.opts.has_error = ctx.script_errors == true
	IDE.opts.on_click = ctx.on_open_ide
	DT.opts.on_click = ctx.on_toggle_dt_canvas
	GRID.opts.on_click = ctx.on_toggle_grid
	RAW_NAMES.opts.styles = show_raw_row_names and ICON_STYLES or ICON_STYLES_OFF
	RAW_NAMES.opts.tooltip = Tooltip.loc("toolbar_toggle_raw_row_names_tooltip", show_raw_row_names)
	RAW_NAMES.opts.on_click = ctx.on_toggle_raw_row_names and toggle_raw_names
	IMPORT_EXPORT.opts.on_click = ctx.on_open_import_export

	SideToolbar.draw(d, STATE, panel, z, toolbar_y + 1, ITEMS)
end

mod.hud_studio_blocks_side_toolbar_component = BlocksSideToolbar

return BlocksSideToolbar
