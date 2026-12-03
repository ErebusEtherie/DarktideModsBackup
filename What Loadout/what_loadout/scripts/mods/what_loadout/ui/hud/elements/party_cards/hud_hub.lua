local mod = get_mod("what_loadout")
local Theme = mod and mod.what_loadout_load_module
	and mod.what_loadout_load_module("what_common/theme") or require("what_common/theme")

local UI = mod and mod.what_loadout_load_module
	and mod.what_loadout_load_module("what_common/ui") or require("what_common/ui")
local UIWidget = Theme.widget_api(require("scripts/managers/ui/ui_widget"))
local UIWorkspaceSettings = require("scripts/settings/ui/ui_workspace_settings")
local UIRenderer = require("scripts/managers/ui/ui_renderer")
local UIScenegraph = require("scripts/managers/ui/ui_scenegraph")
local Call = mod and mod.what_loadout_load_module
	and mod.what_loadout_load_module("what_common/call")
	or require("what_common/call")
local call = Call.method
local Names = mod and mod.what_loadout_load_module
	and mod.what_loadout_load_module("what_common/names")
	or require("what_common/names")

local HudElementWhatLoadoutHub = class("HudElementWhatLoadoutHub", "HudElementBase")

-- Match LobbyView's loadout scenegraph and its per-slot offset. The scenegraph
-- supplies the same x=-135 and bottom=940 anchor as the lobby, so these are
-- widget offsets rather than hardcoded screen coordinates.
local CARD_WIDTH = tonumber(mod.what_loadout_card_width) or 300
local CARD_OFFSET_LEFT = 305
local LOBBY_BOTTOM = -225
local SLOT_PITCH = 320
local CARD_Z = 100
local REFRESH_INTERVAL = 0.25
local HUB_RENDER_OPTIONS = {
	talent = (mod.mourningstar_render_options or {}).talent,
	name_hotspot = true,
}

local function setting(name, fallback)
	local getter = mod and mod.get

	if type(getter) == "function" then
		local ok, value = pcall(getter, mod, name)

		if ok and value ~= nil then
			return value
		end
	end

	return fallback
end

local function settings_key()
	return table.concat({
		tostring(Theme.revision()),
		tostring(setting("show_talent_card", true)),
		tostring(setting("curio_band_visibility", true)),
		tostring(setting("show_curio_total", true)),
		tostring(setting("auto_fit_long_blessing_names", true)),
		tostring(setting("truncate_long_blessing_names", false)),
		tostring(setting("weapon_stencil_alpha", 45)),
		tostring(setting("show_blessing_summaries", true)),
		tostring(setting("dossier_level_style", "prestige")),
		tostring(setting("show_havoc_rank_badge", true)),
		tostring(Names.on(mod)),
	}, "|")
end

local function player_name(player)
	local name = Names.real(call, player, "name")
	local profile = call(player, "profile")

	return type(name) == "string" and name ~= ""
		and Names.shown(mod, name, type(profile) == "table" and profile.gender or nil) or nil
end

local function roster()
	local manager = Managers and Managers.player
	local party_manager = Managers and Managers.party_immaterium
	local result = {}
	local seen = {}

	local function add(player)
		if not player or seen[player] then
			return
		end

		seen[player] = true
		local profile = call(player, "profile")

		if profile then
			local order = #result + 1

			result[order] = {
				key = tostring(call(player, "unique_id") or call(player, "account_id") or order),
				player = player,
				profile = profile,
				slot = order,
				order = order,
			}
		end
	end

	-- The local gameplay player is not the same object as the Immaterium
	-- manager's "myself" member, so add it from PlayerManager first.
	add(call(manager, "local_player", 1))

	-- PlayerManager.players() contains every nearby Mourningstar visitor. The
	-- party manager's ordered other_members list is the actual party roster.
	local other_members = call(party_manager, "other_members")

	if type(other_members) == "table" then
		for _, member in ipairs(other_members) do
			add(member)
		end
	end

	return result
end

local function profile_state(profile)
	local loadout = type(profile) == "table" and profile.loadout or nil

	return {
		profile = profile,
		loadout = loadout,
		melee = loadout and loadout.slot_primary,
		ranged = loadout and loadout.slot_secondary,
		curio_1 = loadout and loadout.slot_attachment_1,
		curio_2 = loadout and loadout.slot_attachment_2,
		curio_3 = loadout and loadout.slot_attachment_3,
		talents = type(profile) == "table" and profile.talents or nil,
		true_level = type(mod.stats_extra_levels_signature) == "function"
			and mod.stats_extra_levels_signature(profile) or "absent",
		settings = settings_key(),
	}
end

local function state_matches(entry, state)
	return entry and entry.profile == state.profile
		and entry.loadout == state.loadout
		and entry.melee == state.melee
		and entry.ranged == state.ranged
		and entry.curio_1 == state.curio_1
		and entry.curio_2 == state.curio_2
		and entry.curio_3 == state.curio_3
		and entry.talents == state.talents
		and entry.true_level == state.true_level
		and entry.settings == state.settings
end

local function build_card(player, profile, ui_renderer, index, state)
	if type(mod.build_loadout_for_profile) ~= "function"
		or type(mod.stats_loadout_tooltip) ~= "function" then
		return nil
	end

	local ok, built = pcall(function()
		local loadout = mod.build_loadout_for_profile(profile)

		if type(loadout) ~= "table" then
			return nil
		end

		local options = { talent = HUB_RENDER_OPTIONS.talent, name_hotspot = true, build_profile = profile }
		local passes, height, tooltip_groups = mod.stats_loadout_tooltip(loadout, CARD_WIDTH,
			ui_renderer, player_name(player), nil, options)

		if type(passes) ~= "table" or #passes == 0 or tonumber(height) == nil then
			return nil
		end

		local numeric_height = tonumber(height)
		local definition = UIWidget.create_definition(passes, "loadout", nil,
			{ CARD_WIDTH, numeric_height })
		local widget = UIWidget.init(string.format("wl_mourningstar_%d", index), definition)
		mod.bind_build_save(widget, profile, player_name(player))
		local tooltip = mod.create_loadout_detail_tooltip(
			string.format("wl_mourningstar_tooltip_%d", index), widget, tooltip_groups)

		return {
			widget = widget,
			tooltip = tooltip,
			height = numeric_height,
			profile = state.profile,
			loadout = state.loadout,
			melee = state.melee,
			ranged = state.ranged,
			curio_1 = state.curio_1,
			curio_2 = state.curio_2,
			curio_3 = state.curio_3,
			talents = state.talents,
			true_level = state.true_level,
			settings = state.settings,
		}
	end)

	return ok and built or nil
end

local function release(entry, ui_renderer)
	if entry and entry.tooltip then
		UI.destroy_widget(UIWidget, ui_renderer, entry.tooltip)
	end
	if entry and entry.widget then
		mod.cancel_build_save(entry.widget)
		UI.destroy_widget(UIWidget, ui_renderer, entry.widget)
	end
end

local function clear_cards(self, ui_renderer)
	for _, entry in pairs(self._wl_cards_by_player or {}) do
		release(entry, ui_renderer)
	end

	self._wl_cards_by_player = {}
	self._wl_cards = {}
end

local function card_layout(slot, height, nudge)
	local numeric_slot = math.max(1, tonumber(slot) or 1)
	local numeric_height = tonumber(height) or 0
	local numeric_nudge = tonumber(nudge) or 0

	return {
		x = CARD_OFFSET_LEFT + (numeric_slot - 1) * SLOT_PITCH,
		y = LOBBY_BOTTOM + numeric_nudge - numeric_height,
		z = CARD_Z,
	}
end

local function refresh(self, ui_renderer)
	local previous = self._wl_cards_by_player or {}
	local current = {}
	local cards = {}
	local seen = {}
	local released = {}

	local function release_once(entry)
		if entry and not released[entry] then
			release(entry, ui_renderer)
			released[entry] = true
		end
	end

	for i, item in ipairs(roster()) do
		local state = profile_state(item.profile)
		local entry = previous[item.player]

		if not state_matches(entry, state) then
			release_once(entry)
			entry = build_card(item.player, item.profile, ui_renderer, i, state)
		end

		if entry then
			entry.slot = item.slot
			current[item.player] = entry
			cards[#cards + 1] = entry
			seen[item.player] = true
		end
	end

	for player, entry in pairs(previous) do
		if not seen[player] then
			release_once(entry)
		end
	end

	self._wl_cards_by_player = current
	self._wl_cards = cards
	self._wl_settings = settings_key()
end

function HudElementWhatLoadoutHub.layout(slot, height, nudge)
	return card_layout(slot, height, nudge)
end

function HudElementWhatLoadoutHub.roster()
	return roster()
end

function HudElementWhatLoadoutHub.toggle()
	return mod.toggle_mourningstar_loadout()
end

function HudElementWhatLoadoutHub.close()
	mod.close_mourningstar_loadout()
end

function HudElementWhatLoadoutHub:init(parent, draw_layer, start_scale)
	HudElementWhatLoadoutHub.super.init(self, parent, draw_layer, start_scale, {
		scenegraph_definition = {
			screen = UIWorkspaceSettings.screen,
			canvas_height = {
				horizontal_alignment = "center",
				scale = "fit_height",
				size = { 1920, 0 },
				position = { 0, 0, 0 },
			},
			loadout_pivot = {
				horizontal_alignment = "left",
				parent = "canvas_height",
				vertical_alignment = "bottom",
				size = { 0, 0 },
				position = { 0, -120, 1 },
			},
			loadout = {
				horizontal_alignment = "center",
				parent = "loadout_pivot",
				vertical_alignment = "bottom",
				size = { CARD_WIDTH, 200 },
				position = { 0, 180, 1 },
			},
		},
		widget_definitions = {},
	})

	self._wl_cards_by_player = {}
	self._wl_cards = {}
	self._wl_refresh_timer = 0
end

function HudElementWhatLoadoutHub:draw(dt, t, ui_renderer, render_settings, input_service)
	self._ui_renderer = ui_renderer
	local enabled = true

	if type(mod.is_enabled) == "function" then
		local enabled_ok, value = pcall(mod.is_enabled, mod)
		enabled = enabled_ok and value ~= false
	end

	if not enabled or not mod.mourningstar_loadout_open then
		if not enabled then mod.close_mourningstar_loadout() end
		return
	end

	self._wl_refresh_timer = self._wl_refresh_timer - (tonumber(dt) or 0)

	if self._wl_refresh_timer <= 0 then
		self._wl_refresh_timer = REFRESH_INTERVAL
		local ok, err = pcall(refresh, self, ui_renderer)

		if not ok then
			if not self._wl_reported_failure then
				self._wl_reported_failure = true
				if type(mod.error) == "function" then
					mod:error("Mourningstar card build failed safely: %s", tostring(err))
				end
			end

			return
		end
	end

	if #self._wl_cards == 0 then
		return
	end

	local input = Managers and Managers.input
	local service = input and input.get_input_service and
		input:get_input_service("View") or input_service

	render_settings.start_layer = self._draw_layer
	UIRenderer.begin_pass(ui_renderer, self._ui_scenegraph, service, dt, render_settings)

	local nudge = setting("lobby_nudge_y", 0)

	for _, entry in ipairs(self._wl_cards) do
		local layout = card_layout(entry.slot, entry.height, nudge)
		local widget = entry.widget

		widget.offset[1] = layout.x
		widget.offset[2] = layout.y
		widget.offset[3] = layout.z
		widget.visible = true
		UIWidget.draw(widget, ui_renderer)
	end
	-- Draw tooltips after card hotspots so later columns cannot cover them.
	for _, entry in ipairs(self._wl_cards) do
		if entry.tooltip then
			mod.position_loadout_detail_tooltip(self, entry.widget, entry.tooltip)
			UIWidget.draw(entry.tooltip, ui_renderer)
		end
	end

	UIRenderer.end_pass(ui_renderer)
end

function HudElementWhatLoadoutHub:destroy(ui_renderer)
	mod.close_mourningstar_loadout()
	clear_cards(self, ui_renderer)
	HudElementWhatLoadoutHub.super.destroy(self, ui_renderer)
end

function HudElementWhatLoadoutHub:set_visible(visible, ui_renderer, use_retained_mode)
	if not visible then mod.close_mourningstar_loadout() end
	HudElementWhatLoadoutHub.super.set_visible(self, visible, ui_renderer, use_retained_mode)
end

-- The shared native tooltip positioning expects the same scenegraph accessors
-- as BaseView. HUD elements do not inherit those helpers.
function HudElementWhatLoadoutHub:_scenegraph_world_position(id, scale, scenegraph)
	return UIScenegraph.world_position(scenegraph or self._ui_scenegraph, id, scale)
end

function HudElementWhatLoadoutHub:_scenegraph_size(id, scenegraph)
	local size = (scenegraph or self._ui_scenegraph)[id].size
	return size[1], size[2]
end

return HudElementWhatLoadoutHub
