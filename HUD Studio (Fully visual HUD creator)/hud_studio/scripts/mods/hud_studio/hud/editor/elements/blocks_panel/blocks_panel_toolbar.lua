
local mod = get_mod("hud_studio")

if mod.hud_studio_panel_toolbar_component then
	return mod.hud_studio_panel_toolbar_component
end

local Button = mod:core(mod.hud_studio_button_component, "hud/editor/elements/button/button")
local Tooltip = mod:core(mod.hud_studio_tooltip_component, "hud/editor/elements/tooltip/tooltip")
local Icons = mod:core(mod.hud_studio_editor_icons, "hud/editor/elements/icon/editor_icons")
local Band = mod:core(mod.hud_studio_layout_band, "hud/editor/elements/layout/band")
local C = mod:core(mod.hud_studio_toolbar_constants, "hud/editor/elements/panel/toolbar_constants")
local Singleton = mod:core(mod.hud_studio_layout_singleton, "hud/editor/elements/layout/singleton")
local rect, set = Singleton.rect, Singleton.set
local NodeTypes = mod:core(mod.hud_studio_node_registry, "blocks/registry")

local ICON_STYLES = C.ICON_BUTTON_STYLES

local NODE_ICONS = {
	text = Icons.draw_add_text_node_icon,
	rect = Icons.draw_add_rect_node_icon,
	progress_bar = Icons.draw_add_progress_bar_node_icon,
}

local NEEDS_BLOCK = "add_node_disabled_tooltip"
local COPY_TOOLTIP = { id = "copy_selection_tooltip", disabled_id = NEEDS_BLOCK }
local DELETE_TOOLTIP = { id = "delete_selection_tooltip", disabled_id = NEEDS_BLOCK }

local _add_node_tooltips = {}

---@param type_id string
---@return TooltipSpec
local function add_node_tooltip(type_id)
	local spec = _add_node_tooltips[type_id]
	if spec then
		return spec
	end

	local id = "add_" .. type_id .. "_tooltip"
	local text = mod:localize(id)
	if type(text) ~= "string" or text:sub(1, 1) == "<" then
		local node_type = NodeTypes.get(type_id)
		spec = { text = (node_type and node_type.label) or type_id, disabled_id = NEEDS_BLOCK }
	else
		spec = { id = id, disabled_id = NEEDS_BLOCK }
	end
	_add_node_tooltips[type_id] = spec
	return spec
end

local PanelToolbar = {}

PanelToolbar.HEIGHT = C.L.TOOLBAR_H

---@class PanelToolbarLayout
---@field add_folder Rect
---@field add_block Rect
---@field add_node Rect[]  one per registered node type, in registration order
---@field copy Rect
---@field delete Rect

local BAND = {}

---@type PanelToolbarLayout
local L = {
	add_folder = rect(),
	add_block = rect(),
	add_node = {}, 
	copy = rect(),
	delete = rect(),
}

---@return PanelToolbarLayout
function PanelToolbar.layout(x, y, w)
	local band = Band.reset(BAND, x, w, C.L.PAD, C.L.BTN_GAP)
	local btn_y = y + C.L.PAD + C.L.TOOLBAR_Y_OFFSET

	set(L.add_folder, Band.left(band, C.L.BTN_W, C.L.BTN_GROUP_GAP), btn_y, C.L.BTN_W, C.L.BTN_H)
	set(L.add_block, Band.left(band, C.L.BTN_W, C.L.BTN_GROUP_GAP), btn_y, C.L.BTN_W, C.L.BTN_H)
	for i = 1, #NodeTypes.ids() do
		L.add_node[i] = set(L.add_node[i] or rect(), Band.left(band, C.L.BTN_W), btn_y, C.L.BTN_W, C.L.BTN_H)
	end

	set(L.delete, Band.right(band, C.L.BTN_W), btn_y, C.L.BTN_W, C.L.BTN_H)
	set(L.copy, Band.right(band, C.L.BTN_W), btn_y, C.L.BTN_W, C.L.BTN_H)

	return L
end

function PanelToolbar.draw(d, panel, z, toolbar_y, ctx)
	local sel_block = ctx.selected_block
	local node_btn_disabled = sel_block == nil

	local lay = PanelToolbar.layout(panel.x, toolbar_y, panel.w)

	local r = lay.add_folder

	Button.draw(d, "blocks_panel_add_folder", r.x, r.y, z + 1, r.w, r.h, "", {
		shape = "round",
		styles = ICON_STYLES,
		tooltip = Tooltip.loc("add_folder_tooltip"),
		on_click = ctx.on_add_folder,
		icon = Icons.draw_add_group_icon,
	})

	r = lay.add_block
	Button.draw(d, "blocks_panel_add_block", r.x, r.y, z, r.w, r.h, "", {
		shape = "round",
		styles = ICON_STYLES,
		tooltip = Tooltip.loc("add_block_tooltip"),
		on_click = ctx.on_add_block,
		icon = Icons.draw_add_block_icon,
	})

	local type_ids = NodeTypes.ids()
	for i = 1, #type_ids do
		local nb = type_ids[i]
		local node_type = NodeTypes.get(nb)
		r = lay.add_node[i]

		Button.draw(d, "blocks_panel_add_" .. nb, r.x, r.y, z + 1, r.w, r.h, "", {
			shape = "round",
			styles = ICON_STYLES,
			disabled = node_btn_disabled,
			tooltip = add_node_tooltip(nb),
			on_click = function()
				ctx.on_add_node(sel_block, nb)
			end,
			icon = node_type.draw_add_icon or NODE_ICONS[nb] or NODE_ICONS.rect,
		})
	end

	r = lay.copy
	Button.draw(d, "blocks_panel_copy", r.x, r.y, z, r.w, r.h, "", {
		shape = "round",
		styles = ICON_STYLES,
		disabled = node_btn_disabled,
		tooltip = COPY_TOOLTIP,
		on_click = ctx.on_copy,
		icon = function(d, x, y, z, w, h, c, bc, a)
			Icons.draw_copy_icon(d, x, y, z, w, h, c, bc, a, 17)
		end,
	})

	r = lay.delete
	Button.draw(d, "blocks_panel_delete", r.x, r.y, z + 1, r.w, r.h, "", {
		shape = "round",
		styles = ICON_STYLES,
		disabled = node_btn_disabled,
		tooltip = DELETE_TOOLTIP,
		on_click = ctx.on_delete,
		icon = Icons.draw_trash_icon,
	})
end

mod.hud_studio_panel_toolbar_component = PanelToolbar

return PanelToolbar
