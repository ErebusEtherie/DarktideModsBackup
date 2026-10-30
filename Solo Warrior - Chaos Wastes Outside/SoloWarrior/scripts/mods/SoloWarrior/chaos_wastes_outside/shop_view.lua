local mod = get_mod("SoloWarrior")
local UIWidget = require("scripts/managers/ui/ui_widget")
local UIFontSettings = require("scripts/managers/ui/ui_font_settings")
local ButtonPassTemplates = require("scripts/ui/pass_templates/button_pass_templates")

local VIEW_NAME = "chaos_wastes_outside_boon_shop"
local View = class("ChaosWastesOutsideBoonShopView", "BaseView")

local scenegraph = {
	screen = { scale = "fit", size = { 1920, 1080 }, position = { 0, 0, 80 } },
	panel = { parent = "screen", vertical_alignment = "center", horizontal_alignment = "center", size = { 1100, 620 }, position = { 0, 0, 1 } },
	title = { parent = "panel", vertical_alignment = "top", horizontal_alignment = "center", size = { 1000, 64 }, position = { 50, 34, 3 } },
	status = { parent = "panel", vertical_alignment = "top", horizontal_alignment = "center", size = { 1000, 72 }, position = { 50, 112, 3 } },
	minoris_card = { parent = "panel", vertical_alignment = "top", horizontal_alignment = "left", size = { 430, 250 }, position = { 80, 215, 2 } },
	majoris_card = { parent = "panel", vertical_alignment = "top", horizontal_alignment = "left", size = { 430, 250 }, position = { 590, 215, 2 } },
	minoris_button = { parent = "panel", vertical_alignment = "top", horizontal_alignment = "left", size = { 430, 62 }, position = { 80, 490, 4 } },
	majoris_button = { parent = "panel", vertical_alignment = "top", horizontal_alignment = "left", size = { 430, 62 }, position = { 590, 490, 4 } },
	close_button = { parent = "panel", vertical_alignment = "top", horizontal_alignment = "center", size = { 240, 52 }, position = { 430, 555, 4 } },
}

local widgets = {
	background = UIWidget.create_definition({
		{ pass_type = "rect", style = { color = { 245, 8, 9, 10 } } },
		{ pass_type = "texture", value = "content/ui/materials/frames/frame_tile_2px", style = { color = Color.terminal_text_header(255, true) } },
	}, "panel"),
	title = UIWidget.create_definition({
		{ value_id = "text", pass_type = "text", style = table.merge_recursive(table.clone(UIFontSettings.header_1), { text_vertical_alignment = "center", horizontal_alignment = "center", text_color = Color.terminal_text_header(255, true) }) },
	}, "title", { text = mod:localize("cwo_shop_title") }),
	status = UIWidget.create_definition({
		{ value_id = "text", pass_type = "text", style = table.merge_recursive(table.clone(UIFontSettings.header_4), { text_vertical_alignment = "center", horizontal_alignment = "center", text_color = Color.terminal_text_body(255, true) }) },
	}, "status", { text = "" }),
	minoris_card = UIWidget.create_definition({
		{ pass_type = "rect", style = { color = { 220, 25, 27, 28 } } },
		{ pass_type = "texture", value = "content/ui/materials/frames/frame_tile_2px", style = { color = Color.terminal_text_header(180, true) } },
		{ value_id = "title", pass_type = "text", style = table.merge_recursive(table.clone(UIFontSettings.header_2), { offset = { 26, 20, 2 }, text_color = Color.terminal_text_header(255, true) }) },
		{ value_id = "description", pass_type = "text", style = table.merge_recursive(table.clone(UIFontSettings.header_4), { offset = { 26, 78, 2 }, size = { 378, 145 }, text_color = Color.terminal_text_body(255, true), text_vertical_alignment = "top" }) },
	}, "minoris_card", { title = mod:localize("cwo_shop_minoris"), description = mod:localize("cwo_shop_minoris_desc") }),
	majoris_card = UIWidget.create_definition({
		{ pass_type = "rect", style = { color = { 220, 25, 27, 28 } } },
		{ pass_type = "texture", value = "content/ui/materials/frames/frame_tile_2px", style = { color = Color.terminal_text_header(180, true) } },
		{ value_id = "title", pass_type = "text", style = table.merge_recursive(table.clone(UIFontSettings.header_2), { offset = { 26, 20, 2 }, text_color = Color.terminal_text_header(255, true) }) },
		{ value_id = "description", pass_type = "text", style = table.merge_recursive(table.clone(UIFontSettings.header_4), { offset = { 26, 78, 2 }, size = { 378, 145 }, text_color = Color.terminal_text_body(255, true), text_vertical_alignment = "top" }) },
	}, "majoris_card", { title = mod:localize("cwo_shop_majoris"), description = mod:localize("cwo_shop_majoris_desc") }),
	minoris_button = UIWidget.create_definition(ButtonPassTemplates.default_button, "minoris_button", { original_text = mod:localize("cwo_shop_buy_minoris") }),
	majoris_button = UIWidget.create_definition(ButtonPassTemplates.default_button, "majoris_button", { original_text = mod:localize("cwo_shop_buy_majoris") }),
	close_button = UIWidget.create_definition(ButtonPassTemplates.default_button, "close_button", { original_text = mod:localize("cwo_shop_close") }),
}

local Definitions = { scenegraph_definition = scenegraph, widget_definitions = widgets, legend_inputs = {} }

function View:init(settings_arg, context)
	self._pass_input = false
	self._pass_draw = false
	self._refresh_elapsed = 0
	self._status_text = ""
	-- BaseView.init can enter the view before returning.
	View.super.init(self, Definitions, settings_arg, context)
end

function View:on_enter()
	View.super.on_enter(self)
	local by_name = self._widgets_by_name
	if by_name.minoris_button then by_name.minoris_button.content.hotspot.pressed_callback = callback(self, "cb_purchase", "minoris") end
	if by_name.majoris_button then by_name.majoris_button.content.hotspot.pressed_callback = callback(self, "cb_purchase", "majoris") end
	if by_name.close_button then by_name.close_button.content.hotspot.pressed_callback = callback(self, "cb_close") end
	self:_refresh_status()
end

function View:_refresh_status()
	local status = mod.boon_shop_status and mod.boon_shop_status() or { enabled = false }
	local by_name = self._widgets_by_name
	if not by_name then return end
	if not status.pending and self._status_text == mod:localize("cwo_shop_purchase_requested") then self._status_text = "" end
	local summary
	if status.enabled then
		summary = mod:localize("cwo_shop_balance", tostring(status.currency or 0))
			.. "\n" .. mod:localize("cwo_shop_pool", tostring(status.minoris or 0), tostring(status.majoris or 0))
	else
		summary = mod:localize("cwo_shop_unavailable")
	end
	if self._status_text and self._status_text ~= "" then summary = summary .. "\n" .. self._status_text end
	if by_name.status then by_name.status.content.text = summary end
	if by_name.minoris_button then by_name.minoris_button.content.hotspot.disabled = not status.enabled or status.pending or (status.currency or 0) < (status.minoris_price or 150) or (status.minoris or 0) < 1 end
	if by_name.majoris_button then by_name.majoris_button.content.hotspot.disabled = not status.enabled or status.pending or (status.currency or 0) < (status.majoris_price or 500) or (status.majoris or 0) < 3 end
end

function View:cb_purchase(kind)
	local ok, reason = mod.purchase_boon and mod.purchase_boon(kind)
	if ok then
		self:cb_close()
		return
	end
	self._status_text = mod:localize("cwo_shop_purchase_failed", tostring(reason or ""))
	self:_refresh_status()
end

function View:cb_close()
	if Managers.ui then Managers.ui:close_view(VIEW_NAME) end
end

function View:on_back_pressed()
	self:cb_close()
end

function View:update(dt, t, input_service)
	self._refresh_elapsed = self._refresh_elapsed + (tonumber(dt) or 0)
	if self._refresh_elapsed >= 0.25 then
		self._refresh_elapsed = 0
		self:_refresh_status()
	end
	return View.super.update(self, dt, t, input_service)
end

return View
