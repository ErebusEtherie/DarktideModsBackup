local mod = get_mod("what_loadout")
local Theme = mod.what_loadout_load_module("what_common/theme")

local UI = mod.what_loadout_load_module("what_common/ui")
local UIWidget = Theme.widget_api(require("scripts/managers/ui/ui_widget"))
local Widgets = mod.what_loadout_load_module("ui/view_elements/dossier/widgets")
local Names = mod.what_loadout_load_module("what_common/names")

local EndScreen = {}

local END_PANEL_WIDTH = 440
local END_DOSSIER_BOTTOM = -25
-- Keep loadout cards above the vanilla title and ornaments.
local END_LOADOUT_Z = 100

-- Keep the base position in code because DMF persists setting defaults.
function EndScreen.layout(nudge, height)
	return {
		dossier = END_DOSSIER_BOTTOM + (tonumber(nudge) or 0) - (tonumber(height) or 0),
		depth = END_LOADOUT_Z,
	}
end

-- EndView exposes PlayerInfo rather than Player.
local NAME_METHODS = { "character_name", "user_display_name" }

function EndScreen.player_name(player_info)
	if type(player_info) ~= "table" then
		return nil
	end

	for i = 1, #NAME_METHODS do
		local method = player_info[NAME_METHODS[i]]

		if type(method) == "function" then
			local ok, name = pcall(Names.real, method, player_info)

			if ok and type(name) == "string" and name ~= "" then
				return name
			end
		end
	end

	return nil
end

local shared

local state = "other"
local end_views = setmetatable({}, { __mode = "k" })

-- Query the UI manager because hot reload does not replay on_enter.
local function view_active(view_name)
	local managers = rawget(_G, "Managers")
	local ui = managers and managers.ui

	if not ui then
		return false
	end

	local ok, active = pcall(ui.view_active, ui, view_name)

	return ok and active == true
end

local function view_open()
	return view_active("end_view") or view_active("end_player_view")
end

-- What Stats owns the end board when installed; Loadout uses its hover popup.
local function stats_board_mod()
	local get = rawget(_G, "get_mod")

	if not get then
		return nil
	end

	local ok, found = pcall(get, "what_stats")

	if not (ok and found and type(found.show_scoreboard_view) == "function"
		and type(found.close_scoreboard_view) == "function") then
		return nil
	end

	return found
end

local function stats_board_present()
	return stats_board_mod() ~= nil
end

local function other_mod()
	local get = rawget(_G, "get_mod")

	if not get then
		return nil
	end

	for _, name in ipairs({ "scoreboard", "what_stats" }) do
		local ok, found = pcall(get, name)

		if ok and found and type(found.show_scoreboard_view) == "function"
				and type(found.close_scoreboard_view) == "function" then
			return found
		end
	end

	return nil
end

local function next_state(current, has_other)
	if not has_other then
		return current == "ours" and "none" or "ours"
	end

	if current == "other" then
		return "ours"
	end

	if current == "ours" then
		return "none"
	end

	return "other"
end

EndScreen.next_state = next_state

local function apply(new_state)
	local other = other_mod()
	if state ~= new_state then mod.cancel_build_save() end

	if other then
		if new_state == "other" then
			pcall(other.show_scoreboard_view, other, { end_view = true })
		else
			pcall(other.close_scoreboard_view, other)
		end
	end

	state = new_state
end

local function release(view, slot)
	local owned = slot and slot.wl_end_widgets

	if not owned then
		return
	end

	for i = 1, #owned do
		mod.cancel_build_save(owned[i])
	end
	UI.destroy_widgets(UIWidget, view and view._ui_renderer or slot.wl_end_renderer, owned)

	slot.wl_end_widgets = nil
	slot.wl_end_renderer = nil
end

-- Cache one widget per slot until the view closes.
local function build(view, slot, ui_renderer)
	local player_info = slot.player_info
	local profile = player_info and player_info:profile()
	local loadout = profile and mod.build_loadout_for_profile(profile)

	if not loadout then
		return nil
	end

	local built = {}

	local function add(suffix, passes, height, y, depth, scenegraph_id, widget_width)
		if #passes == 0 then
			return
		end

		local name = string.format("wl_end_%s_%d", suffix, slot.index)
		local definition = UIWidget.create_definition(passes, scenegraph_id or "panel", nil,
			{ widget_width or shared.card_width, height })
		local widget = UIWidget.init(name, definition)
		widget.wl_talent_tooltip = scenegraph_id == "screen"
		widget.wl_tooltip_width = widget.wl_talent_tooltip and (widget_width or shared.card_width) or nil
		widget.wl_tooltip_height = widget.wl_talent_tooltip and height or nil

		widget.wl_row_y = y
		widget.wl_depth = depth
		built[#built + 1] = widget

		return widget
	end

	local player_name = Names.shown(mod, EndScreen.player_name(player_info), profile.gender)
	local passes, height, tooltip_groups = mod.stats_loadout_tooltip(loadout, shared.card_width,
		view._ui_renderer, player_name, nil, { name_hotspot = true })
	local layout = EndScreen.layout(mod:get("end_nudge_y"), height)

	local card_widget = add("dossier", passes, height, layout.dossier, layout.depth)
	mod.bind_build_save(card_widget, profile, player_name)

	local tooltip = Widgets.create_talent_tooltip(
		string.format("wl_end_talent_tooltip_%d", slot.index), card_widget, tooltip_groups)
	if tooltip then
		built[#built + 1] = tooltip
	end

	slot.wl_end_widgets = built
	slot.wl_end_renderer = ui_renderer or view._ui_renderer
	slot.wl_theme_revision = Theme.revision()

	return built
end

function EndScreen.owns_tab()
	return view_open() and mod:is_enabled() and mod:get("end_screen_cards") ~= false
		and not stats_board_present()
end

function EndScreen.release_all()
	for view in pairs(end_views) do
		local slots = view._spawn_slots

		for i = 1, #(slots or {}) do
			release(view, slots[i])
		end

		end_views[view] = nil
	end
end

function EndScreen.cycle()
	if not EndScreen.owns_tab() then
		if view_open() then
			local stats = stats_board_mod()

			if stats and type(stats.cycle_end_screen) == "function" then
				pcall(stats.cycle_end_screen, stats)
			end
		end

		return
	end

	local other = other_mod()

	if state == "other" and other and type(other.end_board_advance) == "function" then
		local ok, consumed = pcall(other.end_board_advance)

		if ok and consumed then
			return
		end
	end

	apply(next_state(state, other ~= nil))
end

function EndScreen.init(deps)
	shared = deps

	mod:hook_safe("EndView", "on_enter", function(self)
		end_views[self] = true
-- Apply scoreboard visibility through its API to avoid persisting a stale state.
		apply(other_mod() and "other" or "none")
	end)

	mod:hook_safe("EndView", "on_exit", function(self)
		local slots = self._spawn_slots

		for i = 1, #(slots or {}) do
			release(self, slots[i])
		end

		end_views[self] = nil
	end)

	mod:hook_safe("EndView", "_draw_widgets", function(self, dt, t, input_service, ui_renderer, render_settings)
		end_views[self] = true
		if state ~= "ours" or stats_board_present() or not mod:is_enabled()
				or mod:get("end_screen_cards") == false then
			return
		end

		local slots = self._spawn_slots

		if not slots then
			return
		end

-- Keep the selected loadout tab visible while rewards overlay EndView.
		local alpha = view_active("end_player_view") and 1 or self._widget_alpha

		for i = 1, #slots do
			local slot = slots[i]
			if slot.wl_end_widgets and slot.wl_theme_revision ~= Theme.revision() then release(self, slot) end
			local widgets = slot.occupied and (slot.wl_end_widgets or build(self, slot, ui_renderer))
			local panel_offset = slot.widget and slot.widget.offset

			if widgets and panel_offset then
				local x = panel_offset[1] + (END_PANEL_WIDTH - shared.card_width) * 0.5

				for j = 1, #widgets do
					local widget = widgets[j]

					if widget.wl_talent_tooltip then
						Widgets.position_talent_tooltip(self, widget.wl_tooltip_source, widget)
					else
						widget.offset[1] = x
						widget.offset[2] = widget.wl_row_y
						widget.offset[3] = widget.wl_depth
					end
					widget.alpha_multiplier = alpha

					UIWidget.draw(widget, ui_renderer)
				end
			end
		end
	end)
end

return EndScreen
