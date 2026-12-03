local mod = get_mod("what_loadout")
local Theme = mod.what_loadout_load_module and mod.what_loadout_load_module("what_common/theme")
	or require("what_common/theme")

local UI = mod.what_loadout_load_module and mod.what_loadout_load_module("what_common/ui")
	 or require("what_common/ui")
local UIWidget = Theme.widget_api(require("scripts/managers/ui/ui_widget"))
local Hud = require("scripts/utilities/ui/hud")

local InGame = {}

local WIDGET = "wl_ingame_compact"
local CARD_WIDTH = 560
local CARD_HEIGHT = 82
local DEFAULT_X = 33
local DEFAULT_Y = -12
local DEPTH = 100
-- Bump this when compact card geometry or pass layout changes.
local LAYOUT_VERSION = 17

local shared

local EMPTY_WEAPON = { rarity = 1 }
local EMPTY_LOADOUT = { melee = EMPTY_WEAPON, ranged = EMPTY_WEAPON }
local cards_by_panel = {}
local overlay_cache_t
local overlay_cache_active

local function enable_retained_passes(passes)
	for i = 1, #passes do
		passes[i].retained_mode = true
	end
end

local function add_definitions(instance)
	if not shared or instance.scenegraph_definition[WIDGET] then
		return
	end

	instance.scenegraph_definition[WIDGET] = {
		horizontal_alignment = "left",
		parent = "background",
		vertical_alignment = "top",
		size = { CARD_WIDTH, CARD_HEIGHT },
		position = { DEFAULT_X, DEFAULT_Y, DEPTH },
	}
	local passes = shared.Widgets.compact_loadout_card_passes(EMPTY_LOADOUT, CARD_WIDTH, nil, true)
	enable_retained_passes(passes)
	instance.widget_definitions[WIDGET] = UIWidget.create_definition(passes, WIDGET, { visible = false }, { CARD_WIDTH, CARD_HEIGHT })
end

local function copy_color(target, source)
	if type(target) ~= "table" or type(source) ~= "table" then
		return
	end

	for i = 1, 4 do
		target[i] = source[i]
	end
	for _, key in ipairs({"_what_theme_owner", "_what_theme_role", "_what_theme_alpha",
			"_what_theme_base_alpha", "_what_theme_factor", "_what_theme_rgb_factor"}) do
		target[key] = source[key]
	end
end

local function copy_vector(target, source)
	if type(target) ~= "table" or type(source) ~= "table" then
		return
	end

	for i = 1, #source do
		target[i] = source[i]
	end
end

local function copy_style(target, source)
	if type(target) ~= "table" or type(source) ~= "table" then
		return
	end

	if source.font_size then
		target.font_size = source.font_size
	end
	if source.single_line ~= nil then target.single_line = source.single_line end

	if source.text_horizontal_alignment then
		target.text_horizontal_alignment = source.text_horizontal_alignment
	end

	if source.text_vertical_alignment then
		target.text_vertical_alignment = source.text_vertical_alignment
	end

	copy_vector(target.offset, source.offset)
	copy_vector(target.size, source.size)
	copy_color(target.text_color, source.text_color)
	copy_color(target.color, source.color)
end

-- Copy geometry and dynamic material values when refreshing so hot-reloaded
-- HUD widgets migrate cleanly.
local function populate(widget, passes)
	for i = 1, #passes do
		local pass = passes[i]
		local id = pass.style_id or pass.value_id

		copy_style(id and widget.style[id], pass.style)

		if pass.pass_type == "text" and pass.value_id then
			widget.content[pass.value_id] = pass.value or ""
		elseif pass.pass_type == "texture" and pass.value_id then
			widget.content[pass.value_id] = pass.value or ""
		end
	end

	widget.dirty = true
end

local function hide_obsolete_passes(widget)
	for id in pairs(widget.content) do
		local obsolete = type(id) == "string" and (string.sub(id, 1, 18) == "wl_compact_talent_" or id == "wl_compact_melee_label" or id == "wl_compact_ranged_label")

		if obsolete then
			widget.content[id] = ""
		end
	end

	for id, style in pairs(widget.style) do
		local obsolete = type(id) == "string" and (string.sub(id, 1, 18) == "wl_compact_talent_" or id == "wl_compact_top_rule" or id == "wl_compact_melee_label" or id == "wl_compact_ranged_label")

		if obsolete then
			if type(style.text_color) == "table" then
				style.text_color[1] = 0
			end

			if type(style.color) == "table" then
				style.color[1] = 0
			end
		end
	end
end

local function card_layout_is_current(self, widget)
	if self._wl_card_layout_version ~= LAYOUT_VERSION then
		return false
	end

	local size = widget.content and widget.content.size
	if type(size) == "table" and (size[1] ~= CARD_WIDTH or size[2] ~= CARD_HEIGHT) then
		return false
	end

	local scenegraph = self._ui_scenegraph and self._ui_scenegraph[WIDGET]
	local scenegraph_size = scenegraph and scenegraph.size
	if type(scenegraph_size) == "table" and (scenegraph_size[1] ~= CARD_WIDTH or scenegraph_size[2] ~= CARD_HEIGHT) then
		return false
	end

	local position = scenegraph and scenegraph.position
	if type(position) == "table" and (position[1] ~= DEFAULT_X or position[2] ~= DEFAULT_Y) then
		return false
	end

	local background = widget.style and widget.style.wl_compact_bg
	local background_size = background and background.size
	if type(background_size) == "table" and (background_size[1] ~= CARD_WIDTH or background_size[2] ~= CARD_HEIGHT) then
		return false
	end

	return true
end

local function migrate_layout(self, widget)
	if card_layout_is_current(self, widget) then
		return false
	end

	hide_obsolete_passes(widget)
	local passes = shared.Widgets.compact_loadout_card_passes(EMPTY_LOADOUT, CARD_WIDTH, nil, true)
	enable_retained_passes(passes)
	for i = 1, #widget.passes do
		widget.passes[i].retained_mode = true
	end

	for _, pass in ipairs(passes) do
		if pass.style_id and not widget.style[pass.style_id] and pass.pass_type ~= "texture" then
			local definition = UIWidget.create_definition({ pass }, widget.scenegraph_id or WIDGET)
			local addition = UIWidget.init((widget.name or WIDGET) .. "_addition", definition)
			for _, initialized in ipairs(addition.passes) do
				widget.passes[#widget.passes + 1] = initialized
			end
			widget.style[pass.style_id] = addition.style[pass.style_id]
			if pass.value_id then widget.content[pass.value_id] = addition.content[pass.value_id] end
		end
	end
	populate(widget, passes)

	if type(self._set_scenegraph_size) == "function" then
		self:_set_scenegraph_size(WIDGET, CARD_WIDTH, CARD_HEIGHT)
	end

	if type(widget.content.size) == "table" then
		widget.content.size[1] = CARD_WIDTH
		widget.content.size[2] = CARD_HEIGHT
	end

	self._wl_card_player = nil
	self._wl_card_primary = nil
	self._wl_card_secondary = nil
	self._wl_card_layout_version = LAYOUT_VERSION

	return true
end

local function set_visible(widget, visible)
	if widget.content.visible ~= visible then
		widget.content.visible = visible
		widget.dirty = true
		return true
	end

	return false
end

local function clear_retained_card(entry, widget)
	if entry.retained_visible and entry.renderer and widget then
		UIWidget.set_visible(widget, entry.renderer, false)
	end

	entry.retained_visible = false
	entry.needs_draw = false
	entry.last_x = nil
	entry.last_y = nil
	entry.last_scale = nil
	entry.last_depth = nil
	entry.renderer = nil
end

local function clear_panel(self)
	local entry = cards_by_panel[self]
	if entry then
		local widget = entry.widget
		local renderer = entry.renderer
		clear_retained_card(entry, entry.widget)
		UI.destroy_widget(UIWidget, renderer, widget)
	end

	cards_by_panel[self] = nil
end

function InGame.release_all()
	for panel, entry in pairs(cards_by_panel) do
		local widget = entry and entry.widget
		local renderer = entry and entry.renderer

		if widget then
			pcall(clear_retained_card, entry, widget)

			-- The retained weapon and gradient passes cache GUI materials on the
			-- widget. Drop those references before DMF unloads the mod packages.
			UI.destroy_widget(UIWidget, renderer, widget)

			panel._wl_card_player = nil
			panel._wl_card_primary = nil
			panel._wl_card_secondary = nil
			panel._wl_card_theme_revision = nil
		end

		cards_by_panel[panel] = nil
	end
end

local function draw_card_at_full_alpha(widget, ui_renderer)
	local render_settings = ui_renderer.render_settings
	local previous_render_alpha = render_settings and render_settings.alpha_multiplier
	local previous_render_intensity = render_settings and render_settings.color_intensity_multiplier
	local previous_renderer_alpha = ui_renderer.alpha_multiplier
	local previous_renderer_intensity = ui_renderer.color_intensity_multiplier
	local previous_widget_alpha = widget.alpha_multiplier
	local previous_widget_intensity = widget.color_intensity_multiplier

	-- The tactical overlay fades its own widgets. This card should stay readable
	-- while the overlay opens and while its native player panel fades.
	if render_settings then
		render_settings.alpha_multiplier = 1
		render_settings.color_intensity_multiplier = 1
	end
	ui_renderer.alpha_multiplier = 1
	ui_renderer.color_intensity_multiplier = 1
	widget.alpha_multiplier = 1
	widget.color_intensity_multiplier = 1

	local ok, err = pcall(UIWidget.draw, widget, ui_renderer)

	if render_settings then
		render_settings.alpha_multiplier = previous_render_alpha
		render_settings.color_intensity_multiplier = previous_render_intensity
	end
	ui_renderer.alpha_multiplier = previous_renderer_alpha
	ui_renderer.color_intensity_multiplier = previous_renderer_intensity
	widget.alpha_multiplier = previous_widget_alpha
	widget.color_intensity_multiplier = previous_widget_intensity

	if not ok then error(err, 0) end
end

local function draw_cards_over_tactical_overlay(self, _, _, _, ui_renderer)
	local overlay_scenegraph = self._ui_scenegraph
	local scenegraph_id = overlay_scenegraph and overlay_scenegraph.screen and "screen"

	if not scenegraph_id then
		return
	end

	-- The overlay draws unscaled, but the panels and their positions use HUD scale.
	local overlay_scale, overlay_inverse_scale = ui_renderer.scale, ui_renderer.inverse_scale
	local hud_scale = Hud.hud_scale()
	ui_renderer.scale = hud_scale
	ui_renderer.inverse_scale = 1 / hud_scale

	for _, entry in pairs(cards_by_panel) do
		local panel = entry.panel
		local widget = entry.widget
		local panel_scenegraph = panel and panel._ui_scenegraph
		local background = panel_scenegraph and panel_scenegraph.background
		local position = background and background.world_position

		if entry.visible and widget and panel and panel._widgets_by_name
			and panel._widgets_by_name[WIDGET] == widget and position
			and position[1] and position[2] then
			if entry.renderer and entry.renderer ~= ui_renderer then
				entry.retained_visible = false
				entry.needs_draw = true
			end

			local old_scenegraph_id = widget.scenegraph_id
			local offset = widget.offset or { 0, 0, 0 }
			local old_x, old_y, old_z = offset[1], offset[2], offset[3]
			local x, y = position[1] + DEFAULT_X, position[2] + DEFAULT_Y
			local hud_scale_changed = entry.last_scale ~= hud_scale
			local position_changed = entry.last_x ~= x or entry.last_y ~= y
			local depth_changed = entry.last_depth ~= DEPTH

			widget.scenegraph_id = scenegraph_id
			offset[1] = x
			offset[2] = y
			offset[3] = DEPTH
			widget.offset = offset

			if position_changed or hud_scale_changed or depth_changed then
				widget.dirty = true
			end

			-- Keep the card's retained draw separate from the player panel's fading draw.
			if entry.needs_draw or widget.dirty or not entry.retained_visible then
				-- Retained passes also need an explicit dirty mark when alpha changes;
				-- otherwise the old, faded render can remain cached.
				widget.dirty = true
				draw_card_at_full_alpha(widget, ui_renderer)
				entry.retained_visible = true
				entry.needs_draw = false
				entry.last_x, entry.last_y = x, y
				entry.last_scale = hud_scale
				entry.last_depth = DEPTH
			end

			entry.renderer = ui_renderer

			widget.scenegraph_id = old_scenegraph_id
			offset[1], offset[2], offset[3] = old_x, old_y, old_z
		end
	end

	ui_renderer.scale, ui_renderer.inverse_scale = overlay_scale, overlay_inverse_scale
end

local function tactical_overlay_active()
	local managers = rawget(_G, "Managers")
	local ui = managers and managers.ui
	local hud = ui and ui._hud

	if hud and type(hud.tactical_overlay_active) == "function" then
		local ok, active = pcall(hud.tactical_overlay_active, hud)

		if ok and active then
			return true
		end
	end

	local player_manager = managers and managers.player
	local local_player = player_manager and player_manager:local_player(1)
	local camera = local_player and local_player.camera_handler
	local spectating = camera and (camera._is_hogtied or camera._mode == "dead" or camera._mode == "observer")
	local input_manager = managers and managers.input
	local input = spectating and input_manager and input_manager:get_input_service("Ingame")

	return input and input:get("tactical_overlay_hold") == true or false
end

local function tactical_overlay_active_for_frame(t, dt)
	-- A zero-dt update can happen while paused; read input directly there so a
	-- tactical-overlay toggle is not held in the cache indefinitely.
	if type(t) ~= "number" or dt == 0 then
		return tactical_overlay_active()
	end

	if overlay_cache_t ~= t then
		overlay_cache_t = t
		overlay_cache_active = tactical_overlay_active()
	end

	return overlay_cache_active
end

local function profile_of(player)
	if not player or type(player.profile) ~= "function" then
		return nil
	end

	local ok, profile = pcall(player.profile, player)

	return ok and profile or nil
end

local function load_card(self, player, profile, ui_renderer, widget)
	local shaped = shared.Profile.read_compact(profile)

	populate(widget, shared.Widgets.compact_loadout_card_passes(shaped, CARD_WIDTH, ui_renderer, true))

	self._wl_card_player = player
	self._wl_card_primary = profile.loadout and profile.loadout.slot_primary
	self._wl_card_secondary = profile.loadout and profile.loadout.slot_secondary
	self._wl_card_theme_revision = Theme.revision()
end

local function update_card(self, dt, t, player, ui_renderer)
	local widget = self._widgets_by_name and self._widgets_by_name[WIDGET]

-- Hot reload cannot add a definition to an existing HUD element.
	if not widget then
		return
	end

	local entry = cards_by_panel[self]
	if not entry then
		entry = { panel = self }
		cards_by_panel[self] = entry
	end
	entry.widget = widget
	entry.visible = false

	migrate_layout(self, widget)

	local enabled = mod:is_enabled() and mod:get("in_game_cards") ~= false
	local human = player and type(player.is_human_controlled) == "function" and player:is_human_controlled()
	local active = enabled and human and tactical_overlay_active_for_frame(t, dt)

	if not active then
		set_visible(widget, false)
		clear_retained_card(entry, widget)

		return
	end

	local profile = profile_of(player)

	if not profile then
		set_visible(widget, false)
		clear_retained_card(entry, widget)

		return
	end

	local loadout = profile.loadout
	local primary = loadout and loadout.slot_primary
	local secondary = loadout and loadout.slot_secondary
	local changed = self._wl_card_player ~= player or self._wl_card_primary ~= primary
		or self._wl_card_secondary ~= secondary or self._wl_card_theme_revision ~= Theme.revision()

	if changed then
		load_card(self, player, profile, ui_renderer, widget)
		entry.needs_draw = true
	end

	if set_visible(widget, true) then
		entry.needs_draw = true
	end
	entry.visible = true
end

local function draw_panel_without_compact_card(func, self, ...)
	local widgets = self._widgets
	local card = self._widgets_by_name and self._widgets_by_name[WIDGET]
	local card_index

	if type(widgets) == "table" and card then
		for i = #widgets, 1, -1 do
			if widgets[i] == card then
				card_index = i
				table.remove(widgets, i)
				break
			end
		end
	end

	local ok, result = pcall(func, self, ...)

	if card_index then
		table.insert(widgets, card_index, card)
	end

	if not ok then
		error(result)
	end

	return result
end

function InGame.init(deps)
	shared = deps

	mod:hook_require("scripts/ui/hud/elements/personal_player_panel/hud_element_personal_player_panel_definitions", add_definitions)
	mod:hook_require("scripts/ui/hud/elements/team_player_panel/hud_element_team_player_panel_definitions", add_definitions)
	mod:hook_safe("HudElementPersonalPlayerPanel", "_update_player_features", update_card)
	mod:hook_safe("HudElementTeamPlayerPanel", "_update_player_features", update_card)
	mod:hook("HudElementPlayerPanelBase", "_draw_widgets", draw_panel_without_compact_card)
	mod:hook_safe("HudElementPersonalPlayerPanel", "destroy", clear_panel)
	mod:hook_safe("HudElementTeamPlayerPanel", "destroy", clear_panel)
	mod:hook_safe("HudElementTacticalOverlay", "_draw_widgets", draw_cards_over_tactical_overlay)
end

return InGame
