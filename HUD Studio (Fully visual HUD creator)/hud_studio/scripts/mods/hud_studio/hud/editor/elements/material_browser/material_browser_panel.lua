
local mod = get_mod("hud_studio")

if mod.hud_studio_material_browser_panel_component then
	return mod.hud_studio_material_browser_panel_component
end

local PanelHeader = mod:core(mod.hud_studio_panel_header_component, "hud/editor/elements/panel/panel_header")
local PanelBody = mod:core(mod.hud_studio_panel_body_component, "hud/editor/elements/panel/panel_body")
local Scroll = mod:core(mod.hud_studio_scroll, "hud/editor/input/scroll")
local BrowserLoader = mod:core(mod.hud_studio_browser_loader, "assets/browser_loader")
local C = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants")
local TextEdit = mod:core(mod.hud_studio_text_edit, "hud/editor/input/text/text_edit")
local TextInput = mod:core(mod.hud_studio_text_input_component, "hud/editor/elements/field/text_input")
local Button = mod:core(mod.hud_studio_button_component, "hud/editor/elements/button/button")
local Clipboard = mod.dl.clipboard

local try_localize = mod.dl.loc_helpers.try_localize
local prettify = mod.dl.str.prettify

local btn_plt = mod.dl.component_color.new({ 255, 50, 50, 50 }, { 255, 232, 232, 232 })

local COLOR = {
	TEXT = { 255, 232, 232, 232 },
	HINT_OUTLINE = { 255, 110, 110, 110 },
	CTRL_BG_HOVER = C.COLOR.CTRL_BG_HOVER,
	CTRL_BORDER = C.COLOR.CTRL_BORDER, 
	THUMB_BG = { 150, 14, 14, 14 }, 
	CAT_ACTIVE = { 255, 30, 30, 30 },
	CAT_ACTIVE_HOVER = { 255, 35, 35, 35 },
	THUMB_ACTIVE_BORDER = { 255, 175, 175, 255 },
}

---@type ButtonTextStyles
local CAT_TEXT = { neutral = { align = "left", size = 14 } }
---@type ButtonStyles
local CAT_STYLES = { text = CAT_TEXT }
---@type ButtonStyles
local CAT_STYLES_SELECTED = {
	text = CAT_TEXT,
	backing = { neutral = { color = COLOR.CAT_ACTIVE }, hover = { color = COLOR.CAT_ACTIVE_HOVER } },
}
---@type FieldBackingOpts
local THUMB_HOVER = { color = btn_plt.backing.hover }
---@type FieldBackingOpts
local THUMB_HOVER_SELECTED = { color = COLOR.THUMB_ACTIVE_BORDER }

local _tooltip_cache = {}
local SEARCH_CLEAR_TOOLTIP = { id = "search_clear_tooltip" }

---@type MaterialBrowserPanelCtx
local _ctx

local HEADER_OPTS = { close = {} }
local SEARCH_OPTS = { placeholder = mod:localize("search_placeholder") }
local SEARCH_CLEAR_OPTS = {
	tooltip = SEARCH_CLEAR_TOOLTIP,
	on_mousedown = function()
		TextEdit.commit_if(_ctx.search_ctrl.token)
		_ctx.search_ctrl.set("")
	end,
}

---@class MaterialBrowserCategoryButton
---@field id string
---@field opts ButtonOpts

---@type MaterialBrowserCategoryButton[]
local _category_buttons = {}

---@param index integer
---@return MaterialBrowserCategoryButton
local function category_button(index)
	local button = _category_buttons[index]
	if not button then
		button = {
			id = "mat_browser_cat_" .. index,
			opts = {
				shape = "round",
				on_mousedown = function()
					_ctx.on_click_cat(index)
				end,
			},
		}
		_category_buttons[index] = button
	end
	return button
end

---@class MaterialBrowserThumbButton
---@field id string|nil
---@field id_category integer|nil  the category `id` was built for
---@field material string|nil      what the slot shows this frame
---@field neutral FieldBackingOpts
---@field backing ButtonBackingStyles
---@field opts ButtonOpts

---@type MaterialBrowserThumbButton[]
local _thumb_buttons = {}

---@param slot_index integer
---@return MaterialBrowserThumbButton
local function thumb_button(slot_index)
	local button = _thumb_buttons[slot_index]
	if button then
		return button
	end

	local neutral = {}
	local backing = { neutral = neutral }
	local tooltip = {
		w = 250,
		h = 250,
		stick = false,
		speed = 1.5,
		slot_draw = function(d, x, y, z, w, h)
			d:texture(button.material, x, y, z, w, h, Color.white(255, true))
		end,
	}
	button = {
		neutral = neutral,
		backing = backing,
		opts = {
			shape = "round",
			styles = { backing = backing },
			on_mousedown = function()
				_ctx.on_click_mat(button.material)
			end,
			on_right_click = function()
				Clipboard.copy(button.material, "value")
			end,

			tooltip = function()
				local material = button.material
				local text = _tooltip_cache[material]
				if not text then
					text = prettify(material:match("([^/]+)$"))
						.. "\n\n "
						.. mod:localize("texture_browser_copy_hint")
					_tooltip_cache[material] = text
				end
				tooltip.text = text
				return tooltip
			end,
		},
	}
	_thumb_buttons[slot_index] = button
	return button
end

local FONT_BOLD = mod.dl.fonts.validated("proxima_nova_bold")

local MaterialBrowserPanel = {}

function MaterialBrowserPanel.draw(d, panel, z, lay, dragging, ctx)
	PanelBody.draw(d, panel, lay.frame.h, z)

	_ctx = ctx

	HEADER_OPTS.title = ctx.title
	HEADER_OPTS.close.on_close_panel = ctx.on_close_panel
	PanelHeader.draw(d, panel, z, dragging, HEADER_OPTS)

	local body_z = z + 1
	local scroll_row = ctx.scroll_view.scroll

	Scroll.claim(d, ctx.scroll_view, lay.frame.x, lay.frame.y, lay.frame.w, lay.frame.h, body_z)

	for i = 1, #lay.cats do
		local r = lay.cats[i]
		local button = category_button(i)
		button.opts.styles = ctx.cat_index == i and CAT_STYLES_SELECTED or CAT_STYLES
		Button.draw(d, button.id, r.x, r.y, body_z, r.w, r.h, ctx.cats[i].label, button.opts)
	end

	local sr = lay.search
	SEARCH_OPTS.id = ctx.search_ctrl.token
	if TextInput.draw(d, ctx.search_ctrl, sr, ctx.search_focused, body_z, SEARCH_OPTS) then
		ctx.on_press_search(sr)
	end

	local cr = lay.search_clear
	Button.draw(d, "mat_browser_search_clear", cr.x, cr.y, body_z, cr.w, cr.h, "X", SEARCH_CLEAR_OPTS)

	local mats = ctx.mats
	local cur_mat = ctx.cur_material
	local base = scroll_row * lay.grid.cols
	for s = 1, #lay.grid.slots do
		local r = lay.grid.slots[s]
		local mat = mats[base + s]
		if type(mat) == "table" then

			d:text_left(
				try_localize(mat.group, prettify),
				18,
				r.x,
				r.y,
				body_z,
				lay.grid.w,
				r.h,
				C.COLOR.TITLE_TEXT,
				FONT_BOLD
			)
		elseif mat then
			if BrowserLoader.is_available(mat) then
				local button = thumb_button(s)
				if button.id_category ~= ctx.cat_index then
					button.id = "mat_browser_" .. ctx.cat_index .. "_slot_" .. s
					button.id_category = ctx.cat_index
				end
				local is_picked = cur_mat == mat
				button.material = mat
				button.neutral.material = mat
				button.neutral.color = is_picked and COLOR.THUMB_ACTIVE_BORDER or btn_plt.backing.neutral
				button.backing.hover = is_picked and THUMB_HOVER_SELECTED or THUMB_HOVER
				Button.draw(d, button.id, r.x + 1, r.y + 1, body_z, r.w - 2, r.h - 2, "", button.opts)
				BrowserLoader.pin_material(mat)
			end
		end
	end

	if lay.max_scroll and lay.max_scroll > 0 then
		local sb = lay.scrollbar
		local total_rows = math.ceil(lay.n_mats / lay.grid.cols)
		Scroll.draw_bar(
			d,
			sb.x,
			sb.y,
			sb.w,
			sb.h,
			body_z,
			z + 2,
			lay.grid.visible_rows,
			total_rows,
			scroll_row,
			lay.max_scroll,
			24
		)
	end
end

mod.hud_studio_material_browser_panel_component = MaterialBrowserPanel

return MaterialBrowserPanel
