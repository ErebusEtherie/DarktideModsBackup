local mod = get_mod("strategium")

--[[
	The Strategium panel on the character select screen (MainMenuView).

	It mirrors the operative list on the left: the same terminal_basic
	background and character_selection_top/bottom frame, at the same size and
	height, on the right. Inside, from the top:
	  * the wallet, in the row where the left panel shows Friends / Strike Team
	  * the deck plan: twelve rooms, hover to see, click to open
	  * one info line about the room under the mouse; while a live event is
	    on and no room is pointed at, the event strip in its place
	  * the Quickplay difficulty and the Maelstrom tick box, centred
	  * Quickplay and the Meat Grinder side by side, where the left panel has
	    Create Operative, with a status line where it has the operative slot
	    count

	To make room on the right the panel moves three vanilla things:
	  * the selected operative's name and the Play button go to bottom-centre,
	    under the operative
	  * the vanilla wallet goes (the panel shows it)
	  * the news banner goes (News is in the ESC menu)

	That is the deck plan layout. The other layouts (strategium_layouts) are
	built alongside it, each under its own prefix; the one chosen in the Look
	tab is shown, the rest hidden, and switching is live.
--]]

local UIWidget = require("scripts/managers/ui/ui_widget")

local Panel = {}

local Deck, Flow, Services, Hints, Rooms, Layouts, Theme, Backdrop, Editor, People

Panel.set_deps = function (deps)
	Deck, Flow, Services, Hints, Rooms, Layouts = deps.deck, deps.flow, deps.services, deps.hints, deps.rooms, deps.layouts
	Theme, Backdrop, Editor, People = deps.theme, deps.backdrop, deps.editor, deps.people
end

local PREFIX = "strategium_"
local BACKGROUND = PREFIX .. "background"
local PRELOAD_FIRST = {
	"mission_board",
	"inventory",
}

-- Quickplay and the Meat Grinder side by side in the bottom frame, sharing
-- Create Operative's 412: two of 202, 8 apart (as strategium_layouts'
-- bottom_pair, which isn't loaded yet when this is).
local function pair_button(x)
	return {
		horizontal_alignment = "center",
		vertical_alignment = "bottom",
		parent = BACKGROUND,
		size = {
			202,
			54,
		},
		position = {
			x,
			73,
			4,
		},
		font = 22,
	}
end

Panel.SPEC = {
	prefix = PREFIX,
	parent = BACKGROUND,
	idle_status = "status_idle",
	wallet = {
		x = 20,
		y = 136,
		w = 560,
		h = 46,
		icon_w = 36,
		icon_h = 26,
		icon_gap = 6,
		gap = 22,
		font = 19,
	},
	map = {
		x = 20,
		y = 192,
		w = 560,
		h = 326,
		gap = 8,
		grid_step = 28,
		scan_h = 36,
	},
	tile = {
		icon = 52,
		icon_y = 3,
		name = 18,
		name_min = 14,
		name_y = 57,
		status = 13,
		status_min = 11,
		status_y = 79,
		pad = 6,
		mark = 7,
		mark_gap = 6,
	},
	info = {
		x = 24,
		y = 532,
		w = 552,
		h = 66,
		title = 20,
		status = 15,
		status_y = 3,
		desc = 15,
		desc_y = 29,
		max_lines = 2,
	},
	event = {
		x = 20,
		y = 526,
		w = 560,
		h = 78,
		pad = 10,
		title = 18,
		title_y = 10,
		small = 14,
		time_y = 13,
		objective_y = 36,
		bar_y = 59,
		bar_h = 8,
		reward_beside_bar = true,
		reward_font = 13,
		instead_of_info = true,
		button = {
			x = 400,
			y = 19,
			w = 150,
			h = 40,
			font = 16,
		},
	},
	maelstrom_pop = {
		w = 420,
		gap = 8,
		pad = 12,
		title = 17,
		head = 15,
		small = 13,
		icon = 36,
		icon_gap = 10,
		header_h = 30,
		entry_h = 64,
		more_h = 22,
		max = 3,
		time_w = 64,
	},
	quickplay_row = {
		x = 20,
		y = 614,
		w = 560,
		h = 46,
		arrow = 40,
		arrow_font = 22,
		gap = 8,
		name_w = 150,
		name_font = 22,
		toggle_w = 172,
		toggle_font = 16,
		pip_w = 12,
		pip_h = 28,
		pip_gap = 4,
	},
	quickplay_button = pair_button(-105),
	grinder_button = pair_button(105),
	status = {
		horizontal_alignment = "center",
		vertical_alignment = "bottom",
		parent = BACKGROUND,
		size = {
			440,
			30,
		},
		position = {
			0,
			150,
			4,
		},
		font = 17,
	},
}

local function enabled()
	return mod:is_enabled() and mod:get("show_panel")
end

Panel.enabled = enabled

-- The same three passes as the operative list's character_list_background,
-- on the big panels' shade (Panels: Smoked).
local function background_definition()
	local background = {
		horizontal_alignment = "center",
		scale_to_material = true,
		vertical_alignment = "top",
		size_addition = {
			10,
			30,
		},
		offset = {
			0,
			112,
			0,
		},
		size = {
			600,
			580,
		},
		color = Color.terminal_grid_background(nil, true),
	}

	return UIWidget.create_definition({
		Layouts.shade_pass(background),
		{
			pass_type = "texture",
			style_id = "background",
			value = "content/ui/materials/backgrounds/terminal_basic",
			style = background,
		},
		{
			pass_type = "texture",
			style_id = "frame_top",
			value = "content/ui/materials/frames/character_selection_top",
			style = {
				horizontal_alignment = "center",
				vertical_alignment = "top",
				size = {
					600,
					156,
				},
				offset = {
					0,
					0,
					6,
				},
			},
		},
		{
			pass_type = "texture",
			style_id = "frame_bottom",
			value = "content/ui/materials/frames/character_selection_bottom",
			style = {
				horizontal_alignment = "center",
				vertical_alignment = "bottom",
				size = {
					600,
					134,
				},
				offset = {
					0,
					114,
					50,
				},
			},
		},
	}, BACKGROUND)
end

-- Idempotent: drops anything a previous load added (a DMF reload re-runs this
-- on the same cached definitions table), then adds the current layout.
Panel.add_definitions = function (definitions)
	local scenegraph = definitions.scenegraph_definition
	local widgets = definitions.widget_definitions

	if not scenegraph or not widgets then
		return
	end

	local prefixes = Panel.prefixes()

	prefixes[#prefixes + 1] = Editor.PREFIX
	prefixes[#prefixes + 1] = Backdrop.ATMOSPHERE
	prefixes[#prefixes + 1] = Layouts.WING_PREFIX
	prefixes[#prefixes + 1] = People.PREFIX

	for _, table_ in ipairs({ scenegraph, widgets }) do
		for name in pairs(table_) do
			for _, prefix in ipairs(prefixes) do
				if string.sub(name, 1, #prefix) == prefix then
					table_[name] = nil
				end
			end
		end
	end

	-- The two sides, which go out to the window's edges on a wide screen.
	Layouts.add_wings(scenegraph)

	-- Mirror of character_list_background (left/centre, {100, -60}), on the
	-- right.
	scenegraph[BACKGROUND] = {
		horizontal_alignment = "right",
		parent = Layouts.WING_RIGHT,
		vertical_alignment = "center",
		size = {
			600,
			700,
		},
		position = {
			-100,
			-60,
			1,
		},
	}
	widgets[BACKGROUND] = background_definition()

	Deck.build(scenegraph, widgets, Panel.SPEC)

	for _, name in ipairs(Layouts.NAMES) do
		if name ~= "deck" then
			Deck.build(scenegraph, widgets, Layouts.spec(name))
			Layouts.attach_wings(scenegraph, Layouts.spec(name))
		end
	end

	-- The backdrop's glow and vignette and the theme's particles, under
	-- everything; the people panel and the editor, in the operative list's
	-- place.
	scenegraph[Backdrop.ATMOSPHERE] = Backdrop.atmosphere_node()
	widgets[Backdrop.ATMOSPHERE] = Backdrop.atmosphere_definition()
	widgets[Backdrop.PARTICLES] = Backdrop.particles_definition()

	People.add_definitions(scenegraph, widgets)
	Editor.add_definitions(scenegraph, widgets)

	-- While the editor is open the screen's own hints (Menu, Delete
	-- Operative, ...) stand down: the editor's own take their keys.
	for _, entry in ipairs(definitions.legend_inputs or {}) do
		if not entry.strategium_wrapped then
			local visible = entry.visibility_function

			entry.strategium_wrapped = true
			entry.visibility_function = function (parent, ...)
				if parent._strategium_editing then
					return false
				end

				return not visible or visible(parent, ...)
			end
		end
	end

	-- With the name block moved under the operative, its big class emblem would
	-- sit on the operative's chest: hide just the emblem while the panel is on.
	local info = widgets.character_info

	for _, pass in ipairs(info and info.passes or {}) do
		if pass.value_id == "archetype_icon" then
			pass.visibility_function = function (content, style)
				return not enabled()
			end
		end
	end
end

-- Every layout's prefix, the deck plan's first.
Panel.prefixes = function ()
	local prefixes = {}

	for _, name in ipairs(Layouts.NAMES) do
		prefixes[#prefixes + 1] = Layouts.spec(name).prefix
	end

	return prefixes
end

-- Shows the chosen layout and hides every other: its controller (made the
-- first time it is shown), the screen's own pieces where it wants them, the
-- camera where it wants it.
Panel.switch = function (view, name)
	local controllers = view._strategium_controllers or {}

	view._strategium_controllers = controllers

	for other, controller in pairs(controllers) do
		if other ~= name then
			controller:set_pad_focus(false)
			controller:set_visible(false)
		end
	end

	local active = name and Layouts.spec(name)

	for name_, widget in pairs(view._widgets_by_name) do
		for _, prefix in ipairs(Panel.prefixes()) do
			if string.sub(name_, 1, #prefix) == prefix and not (active and prefix == active.prefix) then
				widget.content.visible = false
			end
		end
	end

	view._strategium_layout = name
	view._strategium = nil

	if name then
		local controller = controllers[name]

		if not controller then
			controller = Deck.new_controller(view, active, {
				visible = function ()
					-- the one panel layout lives in the operative list's frame,
					-- which the editor takes while it is open
					local covered = view._strategium_editing and active.kind == "cells"

					return enabled() and not view._is_main_menu_open and view._strategium_layout == name and not covered
				end,
			})
			controllers[name] = controller
		end

		view._strategium = controller
	end

	Layouts.place(view, name)
	Backdrop.reframe()
end

local function background_view()
	local ui = Managers.ui

	return ui and ui:view_instance("main_menu_background_view")
end

-- What frames the operative: when it changes, frame them again (and put
-- the name and Start under them). The screen's width is part of it: a
-- resized or wider window spreads the layout again.
local function framing_key(view)
	local w, h = Layouts.screen_units(view)

	return table.concat({
		tostring(view._strategium_layout),
		tostring(mod:get("operative_across")),
		tostring(mod:get("operative_distance")),
		tostring(view._strategium_editing),
		string.format("%.0fx%.0f", w, h),
	}, "|")
end

-- The theme, the backdrop and the editor, once a frame.
local function update_look(view, dt)
	local profile = Services.profile()
	local archetype = profile and profile.archetype and profile.archetype.name

	Theme.enabled = mod:is_enabled()
	Theme.update(archetype)
	Theme.adopt_view(view)

	local background = background_view()

	Backdrop.update_light(dt)
	Backdrop.fit_atmosphere(view)
	Backdrop.update_atmosphere(view._widgets_by_name[Backdrop.ATMOSPHERE], dt, mod:is_enabled() and not view._is_main_menu_open)
	Backdrop.update_particles(view._widgets_by_name[Backdrop.PARTICLES], dt, mod:is_enabled() and not view._is_main_menu_open)

	if background then
		Backdrop.update_scene(background, dt)
	end

	local key = framing_key(view)

	if key ~= view._strategium_framing then
		if view._strategium_framing then
			Layouts.place(view, view._strategium_layout)
			Backdrop.reframe()
		end

		view._strategium_framing = key
	end

	-- Where the sides sit (Spread and Height): when it changes, place them
	-- again; the operative's framing stays as it is.
	local sides = Layouts.spread() .. "|" .. Layouts.height()

	if sides ~= view._strategium_sides then
		if view._strategium_sides then
			Layouts.place(view, view._strategium_layout)
		end

		view._strategium_sides = sides
	end

	local facing = mod:get("operative_facing")

	if facing ~= view._strategium_facing then
		view._strategium_facing = facing

		Backdrop.face(background)
	end

	if view._strategium_editor then
		view._strategium_editor:update(dt)
	end
end

Panel.update_look = update_look

local function make_room(view)
	if view._news_element then
		view:_remove_element("news_element")

		view._news_element = nil
	end
end

local function lock_menu_while_queued(view)
	if not Flow.is_busy() then
		return
	end

	local play = view._widgets_by_name.play_button

	if play then
		play.content.hotspot.disabled = true
	end

	local create = view._widgets_by_name.create_button

	if create then
		create.content.hotspot.disabled = true
	end

	for _, widget in ipairs(view._character_list_widgets or {}) do
		if widget.content.hotspot then
			widget.content.hotspot.disabled = true
		end
	end
end

Panel.install = function ()
	mod:hook_require("scripts/ui/views/main_menu_view/main_menu_view_definitions", function (definitions)
		Panel.add_definitions(definitions)
	end)

	mod:hook_safe(CLASS.MainMenuView, "on_enter", function (self)
		-- nothing of ours loads until your operative and portraits are in
		self._strategium_settle_t = 0
		self._strategium_settled = false
		Services.hold_preloads(true)

		self._strategium_controllers = {}
		self._strategium_editor = Editor.new(self)
		self._strategium_editing = nil
		self._strategium_framing = nil
		self._strategium_facing = nil

		People.on_enter(self)
		Panel.switch(self, enabled() and Layouts.active() or nil)

		if enabled() then
			make_room(self)
		end
	end)

	mod:hook_safe(CLASS.MainMenuView, "_create_wallet_element", function (self)
		if not enabled() then
			return
		end

		if self._wallet_element then
			self:_remove_element("wallet_element")

			self._wallet_element = nil
		end

		local background = self._widgets_by_name.wallet_element_background

		if background then
			background.content.visible = false
		end
	end)

	mod:hook_safe(CLASS.MainMenuView, "update", function (self, dt, t, input_service)
		if not self._strategium_controllers then
			return
		end

		update_look(self, dt)

		-- The Look tab's layout, applied the moment it changes.
		local wanted = enabled() and Layouts.active() or nil

		if wanted ~= self._strategium_layout then
			Panel.switch(self, wanted)
		end

		-- the people panel (with the Strategium off too: it gives the
		-- game's list back)
		People.update(self, dt)

		local controller = self._strategium

		if not controller then
			return
		end

		controller:update(dt, t)

		lock_menu_while_queued(self)

		-- Nothing of ours loads while character select loads yours: on
		-- arrival (your operative and every portrait), and again while an
		-- operative you pick streams in. The wait adds up over the visit and
		-- stops at Services.SETTLE_LIMIT. The first time it's all in: the
		-- room icons (if the start of the game didn't get them), the two
		-- screens people open most, then whatever was pointed at meanwhile.
		local busy = not Services.menu_settled(self, self._strategium_settle_t)

		if busy then
			self._strategium_settle_t = (self._strategium_settle_t or 0) + (dt or 0)
			busy = not Services.menu_settled(self, self._strategium_settle_t)
		end

		if busy then
			if not Services.state.holding then
				Services.hold_preloads(true)
			end
		elseif Services.state.holding then
			if not self._strategium_settled then
				self._strategium_settled = true

				Services.load_icons()

				local waiting = Services.state.waiting or {}

				Services.state.waiting = {}

				for _, id in ipairs(PRELOAD_FIRST) do
					Services.state.waiting[#Services.state.waiting + 1] = Rooms.by_id[id]
				end

				for _, room in ipairs(waiting) do
					Services.state.waiting[#Services.state.waiting + 1] = room
				end
			end

			Services.hold_preloads(false)
		end
	end)

	-- The gamepad on the panel: right moves into the deck plan, and while it
	-- is there the screen's own inputs (operative list, Play) stand down.
	mod:hook(CLASS.MainMenuView, "_handle_input", function (func, self, input_service, dt, t)
		local editor = self._strategium_editor

		-- While the editor is open it has the keys; the screen's own inputs
		-- (operative list, Play) stand down.
		if editor and editor:is_open() and input_service then
			if self._is_main_menu_open then
				return func(self, input_service:null_service(), dt, t)
			end

			if input_service:get("back") or input_service:get("close_view") then
				editor:close()
			else
				editor:handle_input(input_service)
			end

			if self._strategium then
				self._strategium:set_pad_focus(false)
			end

			return func(self, input_service:null_service(), dt, t)
		end

		local controller = self._strategium

		if not controller or not input_service then
			return func(self, input_service, dt, t)
		end

		-- With a strike team, Enter is the chat's, as in the Mourningstar: it
		-- opens the Strike Team tab, and the game's chat (shown there from
		-- this frame on) takes the same Enter to start typing. Start and the
		-- gamepad's A still play.
		if People.chat_takes_enter(self) and input_service:get("show_chat") then
			People.set_tab(self, "team")
			controller:set_pad_focus(false)

			return func(self, input_service:null_service(), dt, t)
		end

		-- The people panel: its tabs (the shoulders, Z and C) and the
		-- operatives' grid (the D-pad or the arrow keys).
		if People.handle_input(self, input_service, controller) then
			return func(self, input_service:null_service(), dt, t)
		end

		if not enabled() or self._is_main_menu_open or self._using_cursor_navigation then
			controller:set_pad_focus(false)

			return func(self, input_service, dt, t)
		end

		if not controller:pad_focus() and input_service:get("navigate_right_pressed") then
			controller:set_pad_focus(true)

			return func(self, input_service:null_service(), dt, t)
		end

		if controller:pad_focus() then
			controller:handle_pad(input_service)

			return func(self, input_service:null_service(), dt, t)
		end

		return func(self, input_service, dt, t)
	end)

	mod:hook_safe(CLASS.MainMenuView, "on_exit", function (self)
		self._strategium = nil
		self._strategium_controllers = nil
		self._strategium_editor = nil
		self._strategium_editing = nil

		People.on_exit(self)
		Services.release_preloads()
	end)

	-- The panel layout stands in for the operative list while its
	-- Mourningstar tab is open: the list isn't drawn (nor clickable) then.
	mod:hook(CLASS.MainMenuView, "_draw_character_list", function (func, self, ...)
		if self._strategium_hide_list and enabled() then
			return
		end

		return func(self, ...)
	end)

	-- The operative's framing: where the layout leaves room (or the screen's
	-- centre), as near or far as asked (strategium_backdrop).
	mod:hook(CLASS.MainMenuBackgroundView, "_move_camera", function (func, self, archetype, lerp_t)
		return Backdrop.move_camera(func, self, archetype, lerp_t)
	end)

	mod:hook_safe(CLASS.MainMenuView, "_setup_input_legend", function (self)
		local legend = self._input_legend_element

		if not legend then
			return
		end

		legend:add_entry("loc_strategium_full_view", "cycle_list_primary", function ()
			return enabled() and not self._is_main_menu_open and not self._strategium_editing
		end, function ()
			mod.strategium_toggle_full_view()
		end, "right_alignment")

		-- Customise ([V], the right stick): the theme editor, and its keys
		-- while it is open.
		local function editing(open)
			return function ()
				return mod:is_enabled() and not self._is_main_menu_open and (self._strategium_editing == true) == open
			end
		end

		legend:add_entry("loc_strategium_customise", "hotkey_item_inspect", editing(false), function ()
			if self._strategium_editor then
				self._strategium_editor:open()
			end
		end, "right_alignment")
		legend:add_entry("loc_strategium_editor_reset", "hotkey_menu_special_2", editing(true), function ()
			if self._strategium_editor then
				self._strategium_editor:reset()
			end
		end, "right_alignment")
		legend:add_entry("loc_strategium_editor_done", "hotkey_item_inspect", editing(true), function ()
			if self._strategium_editor then
				self._strategium_editor:close()
			end
		end, "right_alignment")
		legend:add_entry("loc_strategium_editor_tab", "cycle_list_primary", editing(true), function ()
			if self._strategium_editor then
				self._strategium_editor:next_tab(1)
			end
		end, "right_alignment")

		local function pad(in_deck)
			return function ()
				local controller = self._strategium

				return enabled() and not self._is_main_menu_open and not self._strategium_editing and not self._using_cursor_navigation and controller ~= nil and controller:pad_focus() == in_deck
			end
		end

		-- The people panel's tabs, on a gamepad (the shoulders step them in
		-- _handle_input; the hint only names the button).
		legend:add_entry("loc_strategium_people_tab", "navigate_primary_right_pressed", function ()
			return People.shown(self) and not self._using_cursor_navigation
		end, nil, "right_alignment")

		-- With a strike team: the chat's key (named only: Enter is taken in
		-- _handle_input, and the chat takes it too)
		legend:add_entry("loc_strategium_chat", "show_chat", function ()
			return People.chat_takes_enter(self) and not self._strategium_editing
		end, nil, "right_alignment")
		-- (named only: right goes into the deck plan in _handle_input, and
		-- only where the operatives' grid has no column left to walk into)
		legend:add_entry("loc_strategium_pad_deck", "navigate_right_pressed", function ()
			return pad(false)() and People.right_enters_deck(self)
		end, nil, "right_alignment")
		legend:add_entry("loc_strategium_open_room", "confirm_pressed", pad(true), function ()
			if self._strategium then
				self._strategium:open_focused()
			end
		end, "right_alignment")
		legend:add_entry("loc_strategium_pad_back", "back", pad(true), function ()
			if self._strategium then
				self._strategium:set_pad_focus(false)
			end
		end, "right_alignment")
	end)
end

return Panel
