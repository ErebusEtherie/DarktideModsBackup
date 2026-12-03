local mod = get_mod("what_loadout")

local Browser = mod.what_loadout_load_module("ui/views/builds_view/browser")
local BuildFile = mod.what_loadout_load_module("managers/builds/file")
local Profile = mod.what_loadout_load_module("ui/view_elements/dossier/profile")
local Curios = mod.what_loadout_load_module("utilities/curios")
local Widgets = mod.what_loadout_load_module("ui/view_elements/dossier/widgets")
local Json = mod.what_loadout_load_module("what_common/json")
local TalentPreview = mod.what_loadout_load_module("ui/views/talent_builder_view/talent_preview")
local Names = mod.what_loadout_load_module("what_common/names")
local Theme = mod.what_loadout_load_module("what_common/theme")
local UI = mod.what_loadout_load_module("what_common/ui")
local UIWidget = require("scripts/managers/ui/ui_widget")
local WhatLoadoutBuildsView = class("WhatLoadoutBuildsView", "BaseView")

local DETAIL_CARD_WIDTH = Widgets.LOADOUT_CARD_WIDTH

local function saved_card_loadout(browser, record)
	local player = type(record) == "table" and record.player or nil
	if type(player) ~= "table" then return nil end

	local weapons = type(player.weapons) == "table" and player.weapons or {}
	local archetype = player.archetype
	local archetype_icon = Profile and type(Profile.archetype_icon) == "function"
		and Profile.archetype_icon(archetype) or nil
	if browser and type(browser.archetype_label) == "function" then
		local ok, label = pcall(browser.archetype_label, archetype)
		if ok then archetype = label end
	end
	if archetype == nil or archetype == "" or archetype == "unknown" then
		archetype = mod:localize("wl_library_unknown")
	end

	local talents, talent_icons, talent_descriptions
	if Profile and type(Profile.read_saved_talents) == "function" then
		talents, talent_icons, talent_descriptions = Profile.read_saved_talents(player)
	end

	local has_talents = false
	for _, value in pairs(talents or {}) do
		if type(value) == "string" and value ~= "" then
			has_talents = true
			break
		end
	end

	if not has_talents then
		talents = type(player.signature_talents) == "table" and player.signature_talents or {}
	end

	if type(talent_icons) ~= "table" or next(talent_icons) == nil then
		talent_icons = type(player.signature_talent_icons) == "table"
			and player.signature_talent_icons or {}
	end

	if type(talent_descriptions) ~= "table" or next(talent_descriptions) == nil then
		talent_descriptions = type(player.signature_talent_descriptions) == "table"
			and player.signature_talent_descriptions or {}
	end

	local player_name = player.name
	if (type(player_name) ~= "string" or player_name == "") and type(player.profile) == "table" then
		player_name = player.profile.name
	end

	return {
		name = browser and browser:shown_name(player_name) or player_name,
		archetype = archetype,
		archetype_icon = archetype_icon,
		melee = Profile.read_saved_weapon(weapons.melee, "melee"),
		ranged = Profile.read_saved_weapon(weapons.ranged, "ranged"),
		talents = talents or {},
		talent_icons = talent_icons or {},
		talent_descriptions = talent_descriptions or {},
		curios = Curios.read_saved_player(player, Profile.trait_name, Profile.trait_description) or {},
	}
end

local function standalone_card_passes(view, loadout, record)
	-- Saved builds must use the same dossier builder as the live card views.
	-- Keeping a second pass layout here makes fixes apply to only some views.
	if type(mod.stats_loadout_tooltip) ~= "function" then
		return {}, 0
	end

	local build_profile = type(mod.stats_saved_build_profile) == "function"
		and mod.stats_saved_build_profile(record) or nil

	return mod.stats_loadout_tooltip(loadout, DETAIL_CARD_WIDTH, view._ui_renderer, loadout.name, nil,
		{ name_hotspot = build_profile ~= nil, build_profile = build_profile })
end

local function release_tooltips(view)
	local owned = view._talent_tooltip_widgets or {}
	local removed = {}

	for i = 1, #owned do
		local widget = owned[i]
		removed[widget] = true
	end
	UI.destroy_widgets(UIWidget, view._ui_renderer, owned)

	for i = #(view._widgets or {}), 1, -1 do
		if removed[view._widgets[i]] then
			table.remove(view._widgets, i)
		end
	end

	view._talent_tooltip_widgets = nil
end

local function add_tooltips(view, source_widget, tooltip_groups)
	release_tooltips(view)

	local widget = Widgets.create_talent_tooltip("what_loadout_detail_talent_tooltip", source_widget, tooltip_groups)
	if not widget then
		view._talent_tooltip_widgets = {}
		return
	end

	view._widgets[#view._widgets + 1] = widget

	view._talent_tooltip_widgets = { widget }
end

local function replace_detail_widget(view, passes, height, tooltip_groups)
	release_tooltips(view)

	local old = view._widgets_by_name.detail_grid
	local definition = UIWidget.create_definition(passes, "detail_grid", nil, {
		DETAIL_CARD_WIDTH,
		height or 360,
	})
	local replacement = UIWidget.init("what_loadout_detail_grid", definition)

	for i = 1, #(view._widgets or {}) do
		if view._widgets[i] == old then
			view._widgets[i] = replacement
			break
		end
	end

	view._widgets_by_name.detail_grid = replacement
	if old and old ~= replacement then
		UI.destroy_widget(UIWidget, view._ui_renderer, old)
	end

	add_tooltips(view, replacement, tooltip_groups)
end

function WhatLoadoutBuildsView:init(settings)
	local definitions = mod:io_dofile("what_loadout/scripts/mods/what_loadout/ui/views/builds_view/builds_view_definitions")

	self._definitions = definitions
	self._browser = Browser.new(BuildFile, Profile.archetype_label, nil,
		function(key, ...) return mod:localize(key, ...) end)
	WhatLoadoutBuildsView.super.init(self, definitions, settings)
	self._pass_draw = false
end

function WhatLoadoutBuildsView:on_enter()
	WhatLoadoutBuildsView.super.on_enter(self)

	self:_setup_interactions()
	self:_reload()
end

function WhatLoadoutBuildsView:_setup_interactions()
	local widgets = self._widgets_by_name

	for slot = 1, self._definitions.rows do
		local row_slot = slot
		local row = widgets["build_row_" .. slot]

		row.content.hotspot.pressed_callback = function()
			self:_select_slot(row_slot)
		end
	end

	widgets.previous_button.content.hotspot.pressed_callback = function()
		self:_change_page(-1)
	end
	widgets.next_button.content.hotspot.pressed_callback = function()
		self:_change_page(1)
	end
	widgets.reload_button.content.hotspot.pressed_callback = function()
		self:_reload()
	end
	widgets.preview_button.content.hotspot.pressed_callback = function()
		self:_preview_talent_tree()
	end
	widgets.apply_button.content.hotspot.pressed_callback = function()
		if self:_save_comment() == false then return end
		local record = self._browser:current()
		if record then mod.open_saved_build_import(record) end
	end
	widgets.delete_button.content.hotspot.pressed_callback = function()
		self:_delete_build()
	end
	widgets.close_button.content.hotspot.pressed_callback = function()
		self:cb_on_back_pressed()
	end
end

function WhatLoadoutBuildsView:_reload()
	if self:_save_comment() == false then return end

	local _, _, code, err = self._browser:load(Json.decode)

	if code and code ~= "missing" then
		mod.notify_user("wl_library_read_failed", false, tostring(err))
	end

	self:_refresh()
end

function WhatLoadoutBuildsView:_select_slot(slot)
	if self:_save_comment() == false then return end

	local _, changed = self._browser:select_slot(slot)

	if changed then
		self:_refresh()
	end
end

function WhatLoadoutBuildsView:_change_page(amount)
	if self:_save_comment() == false then return end

	local _, changed = self._browser:move(amount)

	if changed then
		self:_refresh()
	end
end

function WhatLoadoutBuildsView:_refresh()
	-- Button callbacks run inside UIWidget.draw. Rebuilding here would shrink
	-- the array while BaseView is iterating its previously captured length.
	self._refresh_requested = true
end

function WhatLoadoutBuildsView:_refresh_widgets()
	local widgets = self._widgets_by_name
	self._browser:use_generated_names(Names.on(mod))
	local rows = self._browser:list_rows()

	widgets.list_title.content.text = self._browser:list_status()

	for slot = 1, self._definitions.rows do
		local row = rows[slot]
		local widget = widgets["build_row_" .. slot]
		local content = widget.content
		local exists = row and row.index ~= nil

		content.visible = exists
		content.index = exists and row.index or nil
		content.text = exists and row.title or ""
		content.text2 = exists and row.subtitle or ""
		content.hotspot.disabled = not exists
		content.hotspot.is_selected = exists and row.index == self._browser.selected_index or false
	end

	local current = self._browser:current()
	local player = current and current.player or nil

	widgets.detail_title.content.text = player
		and mod:localize("wl_library_item_title", self._browser.selected_index,
			tostring(self._browser:shown_name(player.name) or mod:localize("wl_library_unknown")))
		or mod:localize("wl_library_detail_title")
	widgets.saved_date.content.text = current and self._browser:saved_label() or ""
	widgets.library_note.content.text = current and self._browser:library_note() or ""
	widgets.talent_warning.content.text = current and type(mod.saved_build_warning) == "function"
		and mod.saved_build_warning(current) or ""
	local rendered = false
	local card_height

	if current then
		local loadout = saved_card_loadout(self._browser, current)
		local ok, passes, rendered_height, tooltip_groups
		if loadout then
			-- pcall preserves the icon-entry return value after the status flag.
			ok, passes, rendered_height, tooltip_groups = pcall(standalone_card_passes, self, loadout, current)
		end

		if ok and type(passes) == "table" and #passes > 0 then
			card_height = rendered_height
			replace_detail_widget(self, passes, card_height, tooltip_groups)
			rendered = true
		elseif current and not ok then
			mod:error("saved build card rendering failed: %s", tostring(passes))
		end
	end

	if not rendered then
		-- Clear the previous shared card when the selection disappears or the
		-- source data cannot be rendered. Never fall back to a second layout.
		replace_detail_widget(self, self._definitions.empty_detail_passes,
		self._definitions.detail_grid_height, nil)
	end

	local comment = widgets.comment_input.content

	comment.is_writing = false
	comment.selected_text = nil
	comment.input_text = self._browser:comment()
	comment.caret_position = nil
	comment.wl_first_row = 1
	comment.hotspot.disabled = current == nil
	self._comment_was_writing = false

	local page_count = self._browser:page_count()
	local page = tonumber(self._browser.list_page) or 1

	widgets.previous_button.content.hotspot.disabled = page <= 1
	widgets.next_button.content.hotspot.disabled = page >= page_count
	widgets.preview_button.content.hotspot.disabled = current == nil
	widgets.apply_button.content.hotspot.disabled = current == nil
	widgets.delete_button.content.hotspot.disabled = current == nil
	widgets.preview_button.content.original_text = mod:localize("wl_library_preview")
	widgets.delete_button.content.original_text = mod:localize("wl_library_delete")
	self._delete_armed = false
end

function WhatLoadoutBuildsView:_delete_build()
	local current = self._browser:current()

	if not current then
		return
	end

	if not self._delete_armed then
		if self:_save_comment() == false then return end
		self._delete_armed = true
		self._widgets_by_name.delete_button.content.original_text = mod:localize("wl_library_confirm_delete")

		return
	end

	local ok, err = self._browser:delete_current(Json.encode)

	if not ok then
		mod.notify_user("wl_library_delete_failed", false, tostring(err))

		return
	end

	self:_refresh()
end

function WhatLoadoutBuildsView:_preview_talent_tree()
	if self:_save_comment() == false then return end

	local record = self._browser:current()
	local player_manager = Managers.player
	local local_player = player_manager and player_manager:local_player(1)
	local ok_archetypes, archetypes = pcall(require, "scripts/settings/archetype/archetypes")
	local context, err = TalentPreview.context(record, local_player, {
		archetypes = ok_archetypes and archetypes or nil,
		load_layout = require,
	})

	if not context then
		mod.notify_user("wl_library_preview_failed", false, tostring(err))

		return
	end

	-- Keep the library underneath the read-only talent preview; Escape returns
	-- to this browser instead of unwinding the whole UI stack.
	mod._preview_return_pending = false
	mod._preview_back_suppress_frames = nil
	mod._talent_preview_active = true
	local ok, opened_or_error = pcall(Managers.ui.open_view, Managers.ui,
		"talent_builder_view", nil, false, false, nil, context,
		{use_transition_ui = false})

	if not ok then
		mod._talent_preview_active = false
		mod.notify_user("wl_library_preview_open_failed", false, tostring(opened_or_error))
	elseif opened_or_error == false then
		mod._talent_preview_active = false
		mod.notify_user("wl_library_preview_unavailable", false)
	end
end

function WhatLoadoutBuildsView:_save_comment()
	if not self._browser or not self._browser:current() or not self._widgets_by_name then
		return true
	end

	local comment_widget = self._widgets_by_name.comment_input
	local value = comment_widget and comment_widget.content.input_text or ""
	local ok, err = self._browser:set_comment(value, Json.encode)

	if not ok then
		mod.notify_user("wl_library_comment_save_failed", false, tostring(err))
	end

	return ok
end

function WhatLoadoutBuildsView:update(dt, t, input_service, view_data)
	if self._closing then return end
	if self._theme_revision ~= Theme.revision() then
		self._theme_revision = Theme.revision()
		self._refresh_requested = true
	end
	if self._refresh_requested then
		self._refresh_requested = nil
		self:_refresh_widgets()
	end
	if (mod._preview_back_suppress_frames or 0) > 0 and input_service
		and type(input_service.null_service) == "function" then
		-- Ignore the held Back action after the preview consumes Escape.
		input_service = input_service:null_service()
	end
	local comment = self._widgets_by_name.comment_input.content
	local writing = comment.is_writing == true
	local back_pressed = input_service and input_service:get("back")

	if writing then
		local clicked_away = input_service and input_service:get("left_pressed") and not comment.hotspot.is_hover

		if clicked_away or back_pressed then
			comment.is_writing = false
			writing = false
		end
	elseif back_pressed then
		self:cb_on_back_pressed()

		return
	end

	if self._comment_was_writing and not writing then
		self:_save_comment()
	end

	self._comment_was_writing = writing

	local source_widget = self._widgets_by_name.detail_grid
	for _, tooltip in ipairs(self._talent_tooltip_widgets or {}) do
		Widgets.position_talent_tooltip(self, source_widget, tooltip)
	end

	return WhatLoadoutBuildsView.super.update(self, dt, t, input_service, view_data)
end

function WhatLoadoutBuildsView:_draw_widgets(...)
	Theme.apply_widgets(self._widgets)
	return WhatLoadoutBuildsView.super._draw_widgets(self, ...)
end

function WhatLoadoutBuildsView:cb_on_back_pressed()
	if self._closing then return end
	if self:_save_comment() == false then return end
	self._closing = true
	-- Keep the widget array stable until the engine finishes the draw pass.
	for _, tooltip in ipairs(self._talent_tooltip_widgets or {}) do tooltip.content.visible = false end
	Managers.ui:close_view(self.view_name)
end

function WhatLoadoutBuildsView:on_exit()
	self:_save_comment()
	release_tooltips(self)
	WhatLoadoutBuildsView.super.on_exit(self)
end

return WhatLoadoutBuildsView
