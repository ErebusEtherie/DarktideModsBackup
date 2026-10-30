local mod = get_mod("Replays")

require("scripts/ui/hud/elements/hud_element_base")

local UIWorkspaceSettings = require("scripts/settings/ui/ui_workspace_settings")

local definitions = {
	scenegraph_definition = {
		screen = UIWorkspaceSettings.screen,
	},
	widget_definitions = {},
}

local HudElementReplaysMenu = class("HudElementReplaysMenu", "HudElementBase")

HudElementReplaysMenu.init = function(self, parent, draw_layer, start_scale)
	HudElementReplaysMenu.super.init(self, parent, draw_layer, start_scale, definitions)

	self._menu_items = nil
end

HudElementReplaysMenu.menu = function(self)
	local rec = mod.rec

	return rec and rec.menu
end

HudElementReplaysMenu.update = function(self, dt, t, ui_renderer, render_settings, input_service)
	HudElementReplaysMenu.super.update(self, dt, t, ui_renderer, render_settings, input_service)

	local menu = self:menu()

	self._menu_items = nil

	if not menu then
		return
	end

	local ui = Managers.ui

	if not ui or ui:get_hud() ~= self._parent then
		return
	end

	menu.element_update(self, dt, t, ui_renderer, render_settings, input_service)
end

HudElementReplaysMenu._draw_widgets = function(self, dt, t, input_service, ui_renderer, render_settings)
	local menu = self:menu()

	if menu and self._menu_items then
		menu.element_draw(self, ui_renderer, render_settings)
	end
end

HudElementReplaysMenu.destroy = function(self, ui_renderer)
	local menu = self:menu()

	if menu then
		menu.pop_cursor()
	end

	HudElementReplaysMenu.super.destroy(self, ui_renderer)
end

return HudElementReplaysMenu
