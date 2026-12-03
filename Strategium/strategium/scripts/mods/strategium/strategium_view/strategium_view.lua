local mod = get_mod("strategium")

--[[
	The full Strategium: the deck plan at full size, a card for the room under
	the mouse (or the keyboard), Quickplay, and on character select your
	operatives, so you can switch character without closing it.

	Opened with Tab on character select, or with the keybind from the mod
	options on character select or in the Mourningstar.
	Mouse: hover a room to see it, click to open it.
	Keyboard / gamepad: move between rooms, confirm opens, Z / C (bumpers)
	switch operative, secondary left / right change the difficulty, back or
	Tab closes.
--]]

require("scripts/ui/views/base_view")

local ViewElementInputLegend = require("scripts/ui/view_elements/view_element_input_legend/view_element_input_legend")
local Definitions = mod:io_dofile("strategium/scripts/mods/strategium/strategium_view/strategium_view_definitions")

local Modules = mod.strategium_modules
local Deck = Modules.deck
local Flow = Modules.flow
local Services = Modules.services
local Theme = Modules.theme

local PREFIX = Definitions.PREFIX
local OPERATIVE_FONT, OPERATIVE_FONT_MIN = 17, 13

local StrategiumView = class("StrategiumView", "BaseView")

StrategiumView.init = function (self, settings, context)
	StrategiumView.super.init(self, Definitions, settings, context)

	self._allow_close_hotkey = true
	self._pass_input = false
	self._pass_draw = true
end

StrategiumView.on_enter = function (self)
	StrategiumView.super.on_enter(self)

	self._controller = Deck.new_controller(self, Definitions.spec, {
		keyboard_focus = true,
	})

	local title = self._widgets_by_name[PREFIX .. "title"]

	if title then
		title.content.title = mod:localize("full_title")
		title.content.subtitle = mod:localize("full_subtitle")
	end

	for i = 1, Definitions.MAX_OPERATIVES do
		local widget = self._widgets_by_name[PREFIX .. "operative_" .. i]

		if widget then
			widget.content.hotspot.pressed_callback = function ()
				self:_select_operative(i)
			end
		end
	end

	self._operative_fit = {}
	self._legend = self:_add_element(ViewElementInputLegend, "input_legend", 10)
	self._legend:add_entry("loc_strategium_close", "back", nil, callback(self, "_close"), "left_alignment")
	self._legend:add_entry("loc_strategium_open_room", "confirm_pressed", nil, callback(self, "_open_focused"), "right_alignment")
	self._legend:add_entry("loc_strategium_operative", "navigate_primary_right_pressed", function ()
		return self:_menu_view() ~= nil
	end, function ()
		self:_next_operative(1)
	end, "right_alignment")
end

StrategiumView._close = function (self)
	local ui = Managers.ui

	if ui and not ui:is_view_closing(self.view_name) then
		ui:close_view(self.view_name)
	end
end

StrategiumView._open_focused = function (self)
	if self._controller then
		self._controller:open_focused()
	end
end

-- The character select screen underneath, when there is one.
StrategiumView._menu_view = function (self)
	local ui = Managers.ui

	return ui and Flow.on_main_menu() and ui:view_instance("main_menu_view") or nil
end

StrategiumView._operative_widgets = function (self)
	local menu = self:_menu_view()

	return menu and menu._character_list_widgets or nil
end

StrategiumView._select_operative = function (self, i)
	local menu = self:_menu_view()
	local list = self:_operative_widgets()

	if not menu or not list or not list[i] or Flow.is_busy() then
		return
	end

	pcall(menu.on_character_widget_selected, menu, i)
end

StrategiumView._next_operative = function (self, step)
	local menu = self:_menu_view()
	local list = self:_operative_widgets()

	if not menu or not list or #list == 0 then
		return
	end

	local current = menu._selected_character_list_index or 1
	local count = math.min(#list, Definitions.MAX_OPERATIVES)
	local nxt = (current - 1 + (step or 1)) % count + 1

	self:_select_operative(nxt)
end

-- An operative's name at the largest size that fits its button, and cut
-- short (...) when even the smallest is too wide.
StrategiumView._fit_operative = function (self, name, width)
	local cached = self._operative_fit[name]

	if cached then
		return cached.size, cached.text
	end

	local room = width - 20
	local size = OPERATIVE_FONT_MIN

	for s = OPERATIVE_FONT, OPERATIVE_FONT_MIN, -1 do
		if Deck.text_width(self._ui_renderer, name, s) <= room then
			size = s

			break
		end
	end

	local text = Deck.ellipsize(self._ui_renderer, name, size, room)

	self._operative_fit[name] = {
		size = size,
		text = text,
	}

	return size, text
end

StrategiumView._update_operatives = function (self)
	local list = self:_operative_widgets()
	local menu = self:_menu_view()
	local selected = menu and menu._selected_character_list_index

	for i = 1, Definitions.MAX_OPERATIVES do
		local widget = self._widgets_by_name[PREFIX .. "operative_" .. i]
		local entry = list and list[i]
		local profile = entry and entry.content and entry.content.profile

		if widget then
			if profile then
				local size, name = self:_fit_operative(Deck.upper(profile.name or ""), Definitions.OPERATIVE_W)

				widget.content.visible = true
				widget.content.original_text = name
				widget.style.text.font_size = size
				widget.content.hotspot.is_selected = i == selected
				widget.content.hotspot.disabled = Flow.is_busy()
			else
				widget.content.visible = false
			end
		end
	end
end

StrategiumView.update = function (self, dt, t, input_service)
	local controller = self._controller

	-- the same theme as character select
	local profile = Services.profile()

	Theme.update(profile and profile.archetype and profile.archetype.name)

	if controller then
		controller:update(dt, t)
	end

	self:_update_operatives()
	Theme.adopt_view(self)

	return StrategiumView.super.update(self, dt, t, input_service)
end

StrategiumView._handle_input = function (self, input_service, dt, t)
	local controller = self._controller

	if not controller or not input_service then
		return
	end

	if input_service:get("cycle_list_primary") then
		self:_close()

		return
	end

	if input_service:get("navigate_left_pressed") then
		controller:move(-1, 0)
	elseif input_service:get("navigate_right_pressed") then
		controller:move(1, 0)
	elseif input_service:get("navigate_up_pressed") then
		controller:move(0, -1)
	elseif input_service:get("navigate_down_pressed") then
		controller:move(0, 1)
	end

	if input_service:get("navigate_secondary_left_pressed") then
		controller:step_danger(-1)
	elseif input_service:get("navigate_secondary_right_pressed") then
		controller:step_danger(1)
	end

	if input_service:get("navigate_primary_left_pressed") then
		self:_next_operative(-1)
	end
end

StrategiumView.on_exit = function (self)
	if self._legend then
		self._legend = nil

		self:_remove_element("input_legend")
	end

	self._controller = nil

	-- On character select the panel underneath keeps using the preloads.
	if not Flow.on_main_menu() then
		Services.release_preloads()
	end

	StrategiumView.super.on_exit(self)
end

return StrategiumView
