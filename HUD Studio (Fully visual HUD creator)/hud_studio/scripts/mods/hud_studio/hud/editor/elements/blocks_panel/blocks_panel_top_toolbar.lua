
local mod = get_mod("hud_studio")

if mod.panel_top_toolbar_component then
	return mod.panel_top_toolbar_component
end

local Button = mod:core(mod.hud_studio_button_component, "hud/editor/elements/button/button")
local EyeToggle = mod:core(mod.eye_toggle_component, "hud/editor/elements/row/eye_toggle")
local EditorIcons = mod:core(mod.editor_icons, "hud/editor/elements/icon/editor_icons")

local GEO = {
	PAD = 6, 
	ACTION_W = 25, 
}

local grid_line_pad = 3
local grid_line_l, grid_line_gap = GEO.ACTION_W - (grid_line_pad * 2), GEO.ACTION_W / 4

local COLOR = {
	TEXT = { 255, 232, 232, 232 }, 
	STRIP = { 255, 83, 83, 83 }, 
	STRIP_LINE = { 150, 60, 60, 60 }, 
	ACTION_FACE = { 255, 69, 69, 69 }, 
	GRID_LINE = { 100, 200, 200, 200 },
}

local PanelTopToolbar = {}

PanelTopToolbar.HEIGHT = GEO.ACTION_W + GEO.PAD * 2

PanelTopToolbar.GRID_X = GEO.PAD
	+ (GEO.ACTION_W + GEO.PAD) 
	+ (GEO.ACTION_W + GEO.PAD) 
	+ (GEO.ACTION_W + 4 + GEO.PAD) 
	+ (GEO.ACTION_W - 1 + GEO.PAD)

function PanelTopToolbar.draw(d, panel, z, toolbar_y, ctx)
	ctx = ctx or {}

	local all_collapsed = ctx.all_collapsed == true
	local script_errors = ctx.script_errors == true
	local hide_hidden = ctx.hide_hidden == true
	local show_raw_row_names = ctx.show_raw_row_names == true

	d:rect(panel.x, toolbar_y, z, panel.w, PanelTopToolbar.HEIGHT, COLOR.STRIP)
	d:rect(panel.x, toolbar_y + PanelTopToolbar.HEIGHT - 1, z + 10, panel.w, 1, COLOR.STRIP_LINE)

	local lx, ty = panel.x + GEO.PAD, toolbar_y + GEO.PAD

	Button.draw(d, "blk_top_left", lx, ty, z + 1, GEO.ACTION_W, GEO.ACTION_W, "", {
		color = COLOR.ACTION_FACE,
		tooltip = all_collapsed and mod:localize("toolbar_expand_all_tooltip")
			or mod:localize("toolbar_collapse_all_tooltip"),
		on_click = ctx.on_collapse_all,
	})
	EditorIcons.draw_collapse_expand_all_blocks(d, lx, ty, z + 2, all_collapsed)

	lx = GEO.ACTION_W + lx + GEO.PAD

	Button.draw(d, "blk_top_library", lx, ty, z + 1, GEO.ACTION_W, GEO.ACTION_W, "", {
		color = COLOR.ACTION_FACE,
		tooltip = mod:localize("panel_library_title_tooltip"),
		on_click = ctx.on_open_library,
	})
	EditorIcons.draw_library_icon(d, lx, ty, z + 2)

	lx = GEO.ACTION_W + lx + GEO.PAD

	Button.draw(d, "blk_top_ide", lx, ty, z + 1, GEO.ACTION_W + 4, GEO.ACTION_W, "", {
		color = COLOR.ACTION_FACE,
		text_size = 20,
		disabled = not ctx.has_scripts,
		tooltip = (script_errors and mod:localize("toolbar_open_code_editor_errors_tooltip"))
			or (ctx.has_scripts and mod:localize("toolbar_open_code_editor_tooltip"))
			or mod:localize("toolbar_open_code_editor_empty_tooltip"),
		on_click = ctx.on_open_ide,
		has_error = script_errors,
		label_nudge_y = -1,
	})

	lx = GEO.ACTION_W + 4 + lx + GEO.PAD

	Button.draw(d, "blk_top_dt", lx, ty, z + 1, GEO.ACTION_W - 1, GEO.ACTION_W, "", {
		color = COLOR.ACTION_FACE,
		text_color = ctx.dt_canvas_active and Color.red(200, true) or nil,
		text_size = 20,
		tooltip = mod:localize("toolbar_open_dt_canvas"),
		on_click = ctx.select_darktide_canvas,
		has_error = script_errors,
		label_nudge_y = -1,
		label_nudge_x = 1,
	})

	lx = GEO.ACTION_W - 1 + lx + GEO.PAD

	Button.draw(d, "blk_top_grid", lx, ty, z + 1, GEO.ACTION_W, GEO.ACTION_W, "", {
		color = COLOR.ACTION_FACE,
		text_color = ctx.dt_canvas_active and Color.red(200, true) or nil,
		text_size = 20,
		tooltip = mod:localize("toolbar_open_darktide_grid"),

		on_click = ctx.on_toggle_grid,
		has_error = script_errors,
		label_nudge_y = -1,
		label_nudge_x = 1,
	})

	d:rect(lx + grid_line_gap + 1, ty + grid_line_pad, z + 2, 2, grid_line_l, COLOR.GRID_LINE)
	d:rect(lx + (grid_line_gap * 2) + 3, ty + grid_line_pad, z + 2, 2, grid_line_l, COLOR.GRID_LINE)
	d:rect(lx + grid_line_pad, ty + grid_line_gap + 3, z + 2, grid_line_l, 2, COLOR.GRID_LINE)
	d:rect(lx + grid_line_pad, ty + grid_line_gap + 9, z + 2, grid_line_l, 2, COLOR.GRID_LINE)

	local rx = panel.x + panel.w - GEO.PAD - GEO.ACTION_W

	Button.draw(d, "blk_hide_hidden", rx, ty, z + 1, GEO.ACTION_W, GEO.ACTION_W, "", {
		color = COLOR.ACTION_FACE,
		on_click = ctx.on_hide_hidden and function()
			ctx.on_hide_hidden(not hide_hidden)
		end,
	})

	local eye_inset = math.floor((GEO.ACTION_W - EyeToggle.SIZE) / 2) + 1
	EyeToggle.draw(
		d,
		"toggle_mod_canvas_hidden",
		{
			x = rx + eye_inset,
			y = ty + eye_inset,
			w = EyeToggle.SIZE,
			h = EyeToggle.SIZE,
		},
		z + 6,
		{
			mode = "fixed",
			on = not hide_hidden,

			dynamic = false,
			tooltip = function(on)
				return on and mod:localize("canvas_hide_hidden_tooltip") or mod:localize("canvas_show_hidden_tooltip")
			end,
			on_toggle = ctx.on_hide_hidden and function(next_on)

				ctx.on_hide_hidden(not next_on)
			end,
		}
	)

	rx = rx - GEO.PAD - GEO.ACTION_W

	Button.draw(d, "blk_show_raw_row_names", rx, ty, z + 1, GEO.ACTION_W, GEO.ACTION_W, "", {
		color = COLOR.ACTION_FACE,
		label_nudge_x = 0,
		text_color = show_raw_row_names and COLOR.TEXT or { 100, COLOR.TEXT[2], COLOR.TEXT[3], COLOR.TEXT[4] },
		text_size = 18,
		tooltip = mod:localize("toolbar_show_raw_row_names_tooltip"),
		on_click = ctx.on_toggle_raw_row_names and function()
			ctx.on_toggle_raw_row_names(not show_raw_row_names)
		end,
	})
end

mod.panel_top_toolbar_component = PanelTopToolbar

return PanelTopToolbar
