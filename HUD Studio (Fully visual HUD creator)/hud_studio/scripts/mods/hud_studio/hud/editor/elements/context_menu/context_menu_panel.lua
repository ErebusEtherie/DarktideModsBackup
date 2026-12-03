
local mod = get_mod("hud_studio")

if mod.hud_studio_context_menu then
	return mod.hud_studio_context_menu
end

local PanelBody = mod:core(mod.hud_studio_panel_body_component, "hud/editor/elements/panel/panel_body")
local Button = mod:core(mod.hud_studio_button_component, "hud/editor/elements/button/button")
local Band = mod:core(mod.hud_studio_layout_band, "hud/editor/elements/layout/band")
local Icons = mod:core(mod.hud_studio_editor_icons, "hud/editor/elements/icon/editor_icons")
local HudScale = mod:core(mod.hud_studio_scale, "blocks/hud_scale")
local TextMetrics = mod:core(mod.hud_studio_text_metrics, "hud/editor/input/text/text_metrics")

local GEO = {
	WIDTH = 190, 
	ROW_H = 20, 
	ROW_GAP = 4, 
	SEP_H = 8, 
	PAD_V = 4, 
	PAD_H = 3, 
	LABEL_INSET = 12, 
	LABEL_SIZE = 12, 
	LABEL_RIGHT = 4, 
	CARET_RIGHT = 20, 
	ICON_X = 8, 
	ICON_W = 8, 
	HEADING_H = 22, 
	HEADING_LEAD = 5, 
	HEADING_FIRST_LEAD = -5, 
	HEADING_X = 4, 
	HEADING_SIZE = 11, 
	TOOL_SLOTS = 4, 
	TOOL_H = 18, 
	TOOL_GAP = 2, 
	SUB_GAP = 2, 
	SUB_Z = 12, 
}

local HEADING_FONT = mod.dl.fonts.validated("proxima_nova_bold")

local darken, alpha = mod.dl.component_color.helpers.darken, mod.dl.component_color.helpers.alpha
local row_plt = mod.dl.component_color.new({ 255, 72, 72, 72 }, { 255, 232, 232, 232 }, {
	backing = {
		neutral = alpha({ 255, 50, 50, 50 }, 0),
	},
})
local toolbar_plt = mod.dl.component_color.new({ 255, 50, 50, 50 }, { 255, 232, 232, 232 }, {
	backing = {
		hover = darken({ 255, 50, 50, 50 }, 0.05),
	},
})

local COLOR = {
	PANEL_BG = { 255, 62, 62, 62 },
	ROW_BG = row_plt.backing.neutral,
	ROW_BG_HOVER = row_plt.backing.hover,
	ROW_BG_ACTIVE = row_plt.backing.active,

	TOOLBAR_BG = toolbar_plt.backing.neutral,
	TOOLBAR_BG_HOVER = toolbar_plt.backing.hover,
	TOOLBAR_BG_ACTIVE = toolbar_plt.backing.active,

	ROW_BG_CHECKED = row_plt.backing.active, 
	ROW_BG_HIGHLIGHTED = { 255, 46, 46, 46 }, 
	ROW_HOVER = { 255, 70, 70, 70 }, 
	TEXT = { 255, 225, 225, 225 },
	TEXT_HOVER = { 255, 245, 245, 245 },
	SEP = { 150, 40, 40, 40 }, 
	ICON = { 255, 200, 200, 200 },
	HEADING = { 255, 190, 190, 190 },
}

---@type ButtonTextStyles
local ROW_TEXT = { neutral = { align = "left", offsets = { x = GEO.ICON_W + GEO.LABEL_INSET } } }
---@type ButtonStyles
local ROW_STYLES = {
	text = ROW_TEXT,
	backing = {
		neutral = { color = COLOR.ROW_BG },
		hover = { color = COLOR.ROW_BG_HOVER },
		active = { color = COLOR.ROW_BG_ACTIVE },
	},
}
---@type ButtonStyles
local ROW_STYLES_CHECKED = {
	text = ROW_TEXT,
	backing = {
		neutral = { color = COLOR.ROW_BG_CHECKED },
		hover = { color = COLOR.ROW_BG_HOVER },
		active = { color = COLOR.ROW_BG_ACTIVE },
	},
}
---@type ButtonStyles
local ROW_STYLES_HIGHLIGHTED = {
	text = ROW_TEXT,
	backing = {
		neutral = { color = COLOR.ROW_BG_HIGHLIGHTED },
		hover = { color = COLOR.ROW_BG_HOVER },
		active = { color = COLOR.ROW_BG_ACTIVE },
	},
}
---@type ButtonStyles
local TOOL_STYLES = {
	text = { neutral = { color = COLOR.ICON } },
	backing = {
		neutral = { color = row_plt.backing:darken(0.01) },
		hover = { color = COLOR.ROW_BG_HOVER },
		active = { color = COLOR.ROW_BG_ACTIVE },
	},
}

local BODY_OPTS = { full = true, color = COLOR.PANEL_BG }

local ContextMenu = {}

ContextMenu.WIDTH = GEO.WIDTH
ContextMenu.ROW_H = GEO.ROW_H

local function heading_lead(i, after_toolbar)
	return (i == 1) and GEO.HEADING_FIRST_LEAD or GEO.HEADING_LEAD
end

local function item_height(item, i)
	if item.toolbar then
		return GEO.TOOL_H + GEO.ROW_GAP
	elseif item.sep then
		return GEO.SEP_H
	elseif item.heading then
		return heading_lead(i) + GEO.HEADING_H
	end
	return GEO.ROW_H + GEO.ROW_GAP
end

function ContextMenu.height(items)
	local h = GEO.PAD_V * 2
	for i = 1, #items do
		h = h + item_height(items[i], i)
	end
	return h
end

function ContextMenu.rect(x, y, items)
	return { x = x + 8, y = y, w = GEO.WIDTH, h = ContextMenu.height(items) }
end

local _fitted = {}
local function fit(ui_renderer, label, max_w)
	local by_label = _fitted[max_w]
	if not by_label then
		by_label = {}
		_fitted[max_w] = by_label
	end
	local text = by_label[label]
	if not text then
		text = TextMetrics.ellipsize(ui_renderer, label, max_w, GEO.LABEL_SIZE)
		by_label[label] = text
	end
	return text
end

local function fire(ctx, id)
	if not ctx.invoke(id) then
		ctx.close()
	end
end

function ContextMenu.draw(d, menu, z, ctx)
	local items = menu.items
	local rect = ContextMenu.rect(menu.x, menu.y, items)

	PanelBody.draw(d, { x = rect.x - GEO.PAD_H, y = rect.y, w = rect.w + (GEO.PAD_H * 2) }, rect.h, z, BODY_OPTS)

	rect = d:pad_rect_unsafe(rect, 1, 1)

	local row_y = rect.y + GEO.PAD_V
	local sub_item, sub_y

	for i = 1, #items do
		local item = items[i]
		if item.toolbar then

			local tools = item.toolbar
			for t = 1, #tools do
				local tool = tools[t]
				local tool_x, tool_w = Band.col(rect.x, rect.w + 1, item.slots or GEO.TOOL_SLOTS, GEO.TOOL_GAP, tool.slot)
				Button.draw(d, "hud_studio_ctxmenu_tool_" .. tool.id, tool_x, row_y, z, tool_w, GEO.TOOL_H, "", {
					shape = "round",
					styles = TOOL_STYLES,
					tooltip = tool.label,
					on_hover = function()
						menu.sub_id = nil
					end,
					on_click = function()
						fire(ctx, tool.id)
					end,
					icon = tool.icon_draw,
				})
			end
			row_y = row_y + GEO.TOOL_H + GEO.ROW_GAP
		elseif item.heading then
			local previous_item = i > 1 and items[i - 1] or nil
			row_y = row_y + heading_lead(i, previous_item and previous_item.toolbar or false)
			d:text_left(
				item.heading,
				GEO.HEADING_SIZE,
				rect.x + GEO.HEADING_X,
				row_y,
				z + 1,
				rect.w,
				GEO.HEADING_H,
				COLOR.HEADING,
				HEADING_FONT
			)

			row_y = row_y + GEO.HEADING_H
		elseif item.sep then
			row_y = row_y + GEO.SEP_H
		else
			if item.children and item.id == menu.sub_id then
				sub_item, sub_y = item, row_y
			end
			local label_w = rect.w + 1 - GEO.ICON_W - GEO.LABEL_INSET
				- (item.children and GEO.CARET_RIGHT or GEO.LABEL_RIGHT)
			local label = fit(d.ui_renderer, item.label, label_w)
			Button.draw(d, "hud_studio_ctxmenu_row_" .. item.id, rect.x, row_y, z, rect.w + 1, GEO.ROW_H, label, {
				shape = "round",
				styles = item.checked and ROW_STYLES_CHECKED
					or item.highlighted and ROW_STYLES_HIGHLIGHTED
					or ROW_STYLES,

				tooltip = label ~= item.label and item.label or nil,

				on_hover = function()
					menu.sub_id = item.children and item.id or nil
				end,
				on_click = function()
					if item.children then
						menu.sub_id = item.id
					else
						fire(ctx, item.id)
					end
				end,
				slot_draw = function(slot_x, slot_y, slot_z, state)
					if item.children then
						Icons.draw_submenu_caret(
							d,
							slot_x + rect.w - 16,
							slot_y,
							slot_z,
							GEO.ICON_W,
							GEO.ROW_H,
							COLOR.ICON
						)
					end
					if item.icon_draw then
						item.icon_draw(
							d,
							slot_x + GEO.ICON_X,
							slot_y,
							slot_z,
							GEO.ICON_W,
							GEO.ROW_H,
							COLOR.ICON,
							state.current_fill_color
						)
					end
				end,
			})

			row_y = row_y + GEO.ROW_H + GEO.ROW_GAP
		end
	end

	if sub_item then
		ContextMenu.draw_submenu(d, menu, sub_item.children, sub_y, z, ctx)
	end
end

function ContextMenu.draw_submenu(d, menu, children, row_y, z, ctx)
	local screen_w, screen_h = HudScale.screen()
	local span = GEO.WIDTH + GEO.PAD_H * 2 + GEO.SUB_GAP
	local right_x = menu.x + span - 2

	local flip = menu.flip or right_x + GEO.WIDTH + GEO.PAD_H > screen_w
	local sub_x = flip and menu.x - span + 4 or right_x

	local sub_h = ContextMenu.height(children)
	local sub_y = math.max(0, math.min(row_y - GEO.PAD_V - 1, screen_h - sub_h))

	local sub = menu.sub
	if not sub or sub.items ~= children then
		sub = { items = children }
		menu.sub = sub
	end
	sub.x, sub.y, sub.flip = sub_x, sub_y, flip

	ContextMenu.draw(d, sub, z + GEO.SUB_Z, ctx)
	return ContextMenu.rect(sub_x, sub_y, children)
end

mod.hud_studio_context_menu = ContextMenu

return ContextMenu
