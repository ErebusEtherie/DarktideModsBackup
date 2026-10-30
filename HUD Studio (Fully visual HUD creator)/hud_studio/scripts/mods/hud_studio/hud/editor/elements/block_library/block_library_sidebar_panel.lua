---@class mod: DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_block_library_sidebar_panel then
	return mod.hud_studio_block_library_sidebar_panel
end

local CursorState = mod:core(mod.hud_studio_cursor_state, "hud/editor/input/cursor_state")
local Scroll = mod:core(mod.hud_studio_scroll, "hud/editor/input/scroll")
local Button = mod:core(mod.hud_studio_button_component, "hud/editor/elements/button/button")
local Styles = mod:core(mod.hud_studio_block_library_styles, "hud/editor/elements/block_library/block_library_styles")

local SUBHEADING_FONT_SIZE = Styles.SUBHEADING_FONT_SIZE
local SUBHEADING_FONT = Styles.SUBHEADING_FONT
local COLOR = Styles.COLOR
local CAT_STYLES = Styles.CAT_STYLES
local CAT_STYLES_SELECTED = Styles.CAT_STYLES_SELECTED
local CONTROL_STYLES = Styles.CONTROL_STYLES

---@class BlockLibrarySidebarPanel
local SidebarPanel = {}

local SIDEBAR_SLIDE = 16 
local SIDEBAR_INERT_LIFT = 5

local SIDEBAR_BACKDROP = {}
local SIDEBAR_FACE = {}

---@param d Draw
---@param z number
---@param lay LibraryLayout
---@param ctx LibraryPanelView
function SidebarPanel.draw(d, z, lay, ctx)
	local alpha = ctx.sidebar_alpha
	local closing = not ctx.sidebar_open
	local body_z = z + 2
	local text_z = z + 3
	local frame, cats = lay.frame, lay.categories
	local eased = 1 - (1 - alpha) * (1 - alpha)
	local dx = -math.floor((1 - eased) * SIDEBAR_SLIDE + 0.5)

	local top = cats.bounds.y
	local backdrop_h = frame.y + frame.h - top
	local backdrop_z = closing and z + SIDEBAR_INERT_LIFT or z
	local _, _, _, pressed = CursorState.test(d, SIDEBAR_BACKDROP, frame.x, top, frame.w, backdrop_h, backdrop_z)
	Scroll.claim(d, SIDEBAR_BACKDROP, frame.x, top, frame.w, backdrop_h, backdrop_z)
	if pressed and not closing then
		ctx.on_toggle_sidebar(d)
	end

	local b = cats.bounds
	CursorState.test(d, SIDEBAR_FACE, b.x + dx, b.y, b.w, b.h, z + 1)
	Scroll.claim(d, ctx.cats_view, b.x + dx, b.y, b.w, b.h, z + 1)

	local full_alpha = d:alpha()
	d:set_alpha(full_alpha * alpha)
	d:rect(frame.x, top, z, frame.w, backdrop_h, COLOR.SIDEBAR_BACKDROP)
	d:rect(b.x + dx, b.y, z + 1, b.w, b.h, COLOR.PANEL_BG_DARKER)
	d:rect(b.x + dx + b.w - 1, b.y, z + 1, 1, b.h, COLOR.RULE)

	for i = 1, #cats.items do
		local r = cats.items[i]

		local cat = ctx.cats[i]

		if r.w > 0 then
			Button.draw(d, "block_library_cat_" .. i, r.x + dx, r.y, body_z, r.w, r.h, "   " .. cat.caption, {
				styles = ctx.cat_index == i and CAT_STYLES_SELECTED or CAT_STYLES,
				on_mousedown = function()
					ctx.on_select_cat(i)
				end,
			})
		end
	end

	for i = 1, #cats.tags do
		local r = cats.tags[i]
		local name = ctx.cat_tags and ctx.cat_tags[i]
		if name and r.w > 0 then
			Button.draw(d, "block_library_cat_tag_" .. i, r.x + dx, r.y, body_z, r.w, r.h, "   " .. name, {
				styles = ctx.cat_tag_active == i and CAT_STYLES_SELECTED or CAT_STYLES,
				on_mousedown = function()
					ctx.on_select_cat_tag(i)
				end,
			})
		end
	end

	for i = 1, #cats.headings do
		local r = cats.headings[i]
		if r.w > 0 and ctx.cat_headings then
			local caption = ctx.cat_headings[i]
			d:text_left(
				caption,
				SUBHEADING_FONT_SIZE,
				r.x + dx,
				r.y,
				text_z,
				r.w,
				r.h,
				COLOR.SUBHEADING_TEXT,
				SUBHEADING_FONT
			)
		end
	end

	local new_r = cats.new_workspace
	if new_r.w > 0 and ctx.on_new_workspace then
		local caption = ctx.new_workspace_caption
		Button.draw(d, "block_library_new_workspace", new_r.x + dx, new_r.y, body_z, new_r.w, new_r.h, caption, {
			styles = CONTROL_STYLES,
			on_mousedown = ctx.on_new_workspace,
		})
	end

	if cats.max_scroll > 0 then
		local sb = cats.scrollbar
		Scroll.draw_bar(
			d,
			sb.x + dx,
			sb.y,
			sb.w,
			sb.h,
			body_z,
			text_z,
			cats.visible_rows,
			cats.n_rows,
			cats.scroll,
			cats.max_scroll,
			24
		)
	end

	d:set_alpha(full_alpha)
end

mod.hud_studio_block_library_sidebar_panel = SidebarPanel

return SidebarPanel
