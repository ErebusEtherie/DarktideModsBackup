local mod = get_mod("what_loadout")

local MODULE_ROOT = "what_loadout/scripts/mods/what_loadout/"
local module_cache = {}

local function load_module(name)
	local loaded = module_cache[name]
	if loaded == nil then
		loaded = mod:io_dofile(MODULE_ROOT .. name)
		module_cache[name] = loaded
	end
	return loaded
end

mod.what_loadout_load_module = load_module
load_module("what_common/console").guard(mod)
local UI = load_module("what_common/ui")
local ThemeSettings = load_module("what_common/theme_settings")
ThemeSettings.migrate(mod, "what_loadout")
local ThemeDefaults = load_module("what_common/theme")
local Theme = ThemeDefaults.with_ui_colors(ThemeSettings.colors(mod), "what_loadout")
module_cache["what_common/theme"] = Theme
mod.what_theme = Theme

local Notifications = load_module("what_common/notifications")
local NotificationChat = load_module("what_common/notification_chat")
local NotificationI18n = load_module("utilities/ui/i18n")
local Json = load_module("what_common/json")
Json.configure(load_module)
mod.import_theme_palette = load_module("what_common/theme_import").bind(mod, Theme, ThemeSettings,
	Json.decode, "what_loadout")
local send_chat, update_notifications = NotificationChat.bind(mod)
local notify = Notifications.bind(mod, {chat = send_chat})

-- Route ordinary user-facing notices without applying the setting to the
-- first click of the two-click build-save confirmation.
function mod.notify_user(key, popup_only, ...)
	local text = NotificationI18n.format(key, ...)
	notify(text, popup_only)
end

local Curios = load_module("utilities/curios")
local Profile = load_module("ui/view_elements/dossier/profile")
local BuildStats = load_module("utilities/build_stats")
local Widgets = load_module("ui/view_elements/dossier/widgets")
local Dump = load_module("managers/builds/dump")
local Import = load_module("utilities/import")
local BuildFile = load_module("managers/builds/file")
local TalentPreview = load_module("ui/views/talent_builder_view/talent_preview")
local TalentCompatibility = load_module("utilities/talent_compatibility")
local TalentImportUI = load_module("ui/views/talent_builder_view/talent_import_ui")
local EquipmentImport = load_module("ui/views/talent_builder_view/equipment_import")
local EndScreen = load_module("ui/views/end_view/endview")
local InGame = load_module("ui/hud/elements/player_panels/ingame")
local HubInput = load_module("ui/hud/elements/party_cards/hub_input")
local BuildSave = load_module("managers/builds/build_save")
local Names = load_module("what_common/names")
local NameHooks = load_module("what_common/name_hooks")
NameHooks.attach(mod, Names)
mod.confirm_build_save = BuildSave.click
mod.cancel_build_save = BuildSave.cancel
mod.bind_build_save = BuildSave.bind

local UIWidget = Theme.widget_api(require("scripts/managers/ui/ui_widget"))
local TalentLayoutParser = require("scripts/ui/views/talent_builder_view/utilities/talent_layout_parser")
local ProfileUtils = require("scripts/utilities/profile_utils")

local CARD_WIDTH = Widgets.LOADOUT_CARD_WIDTH
mod.what_loadout_card_width = CARD_WIDTH
local CARD_HEIGHT = Widgets.weapon_card_height()
local BAND_HEIGHT = Widgets.curio_band_height()
local function talent_render_options(show_tooltips)
	return {
		talent = {
			columns = 2,
			icon_size = 36,
			show_short_descriptions = false,
			show_tooltips = show_tooltips,
		},
	}
end

-- Every full loadout card uses this configuration. Views may only override
-- interaction details appropriate to their input handling.
local FULL_CARD_RENDER_OPTIONS = talent_render_options(true)
local TALENT_CARD_HEIGHT = Widgets.talent_card_height(FULL_CARD_RENDER_OPTIONS.talent)
local MOURNINGSTAR_RENDER_OPTIONS = talent_render_options(true)
mod.full_card_render_options = FULL_CARD_RENDER_OPTIONS
mod.mourningstar_render_options = MOURNINGSTAR_RENDER_OPTIONS
-- Keep the base position in code because DMF persists setting defaults.
local LOBBY_BOTTOM = -225
-- Keep cards above the lobby chrome, which reaches roughly z 62.
local LOBBY_LOADOUT_Z = 100
local release_lobby_widgets
local lobby_views = setmetatable({}, { __mode = "k" })

local HUB_ELEMENTS_PATH = "scripts/ui/hud/hud_elements_player_hub"
local HUB_ELEMENT = {
	use_hud_scale = false,
	class_name = "HudElementWhatLoadoutHub",
	filename = "what_loadout/scripts/mods/what_loadout/ui/hud/elements/party_cards/hud_hub",
	visibility_groups = {"in_hub_view", "alive"},
}

local function add_hub_element(instance)
	for _, entry in pairs(instance) do
		if entry.class_name == HUB_ELEMENT.class_name then
			return
		end
	end

	instance[#instance + 1] = table.clone(HUB_ELEMENT)
end

-- HUD tables outlive DMF reloads, but their loose-file mappings do not. Remove
-- our entries before a HUD can be rebuilt between unloading and reloading.
local function remove_hub_element()
	for _, instance in ipairs(mod:get_require_store(HUB_ELEMENTS_PATH) or {}) do
		for i = #instance, 1, -1 do
			if type(instance[i]) == "table" and instance[i].class_name == HUB_ELEMENT.class_name then
				table.remove(instance, i)
			end
		end
	end
end

mod:add_require_path(HUB_ELEMENT.filename)
mod:hook_require(HUB_ELEMENTS_PATH, add_hub_element)

Widgets.load_rarity_colors()
Widgets.load_stat_colors()

EndScreen.init({
	card_width = CARD_WIDTH,
})

InGame.init({
	Profile = Profile,
	Widgets = Widgets,
})

mod.cycle_end_screen = EndScreen.cycle
mod.end_screen_owns_tab = EndScreen.owns_tab

mod.toggle_mourningstar_loadout = HubInput.toggle
mod.close_mourningstar_loadout = HubInput.close

mod:hook("HumanGameplay", "_get_input", function(func, self, ...)
	return HubInput.gameplay_input(func(self, ...))
end)

-- DMF only allows one replace-hook per mod on a given function, so the
-- HubInput back-consume and talent-preview Escape suppression share this one.
mod:hook("UIManager", "_update_view_hotkeys", function(func, self)
	if mod.mourningstar_loadout_open and HubInput.consume_back(self) then return end

	if (mod._preview_back_suppress_frames or 0) > 0 then return end
	if mod._talent_preview_active then return end

	return func(self)
end)

mod:command("wl_test", mod:localize("wl_command_test"), function()
	local Test = load_module("tests/test")
	local ok, passed, failed = Test.run_all(mod)

	mod:echo(mod:localize("wl_command_test_result", passed, failed,
		ok and "" or "  <- see lines above"))
end)

mod:command("wl_dump", mod:localize("wl_command_dump"), function()
	mod:echo("what_loadout: curios")
	pcall(Dump.curios, mod, Profile)
	mod:echo("what_loadout: primary weapon")
	pcall(Dump.weapon, mod, Profile)
end)

mod:command("wl_party_dump", mod:localize("wl_command_party_dump"), function()
	pcall(Dump.party, mod)
end)

local function persist_builds(records)
	return BuildFile.update(records, Json.encode, Json.decode)
end

local function talent_import_dependencies()
	return {
		validate_layout = TalentLayoutParser.validate_talent_layouts,
		is_valid = TalentLayoutParser.is_talent_selection_valid,
		capture_state = function()
			local preset_id = ProfileUtils.get_active_profile_preset_id()
			local preset = preset_id and ProfileUtils.get_profile_preset(preset_id)
			local talents = preset and preset.talents
			local saved_talents = {}
			for key, value in pairs(type(talents) == "table" and talents or {}) do
				saved_talents[key] = value
			end
			return {preset_id = preset_id, has_talents = type(talents) == "table",
				talents = saved_talents}
		end,
		restore_state = function(_, snapshot)
			if type(snapshot) ~= "table" or not snapshot.preset_id then return end
			local preset = ProfileUtils.get_profile_preset(snapshot.preset_id)
			if type(preset) ~= "table" then error("active talent preset is no longer available") end
			if snapshot.has_talents then
				local talents = type(preset.talents) == "table" and preset.talents or {}
				for key in pairs(talents) do talents[key] = nil end
				for key, value in pairs(snapshot.talents or {}) do talents[key] = value end
				preset.talents = talents
			else
				preset.talents = nil
			end
			local save = Managers and Managers.save
			if save and type(save.queue_save) == "function" then save:queue_save() end
		end,
		changed = function(selected)
			Managers.event:trigger("event_player_talent_node_updated", selected)
		end,
	}
end

-- Validate the complete saved tree before any import path mutates the open talent view.
function mod.apply_saved_talents(view, record, force)
	local call_ok, applied, result, report = pcall(Import.apply, view, record,
		talent_import_dependencies(), force == true)

	if not call_ok then
		mod:error("talent import failed unexpectedly: %s", tostring(applied))

		return false, "internal error; check the current selection before leaving Talents"
	end

	return applied == true, result, report
end

function mod.preview_force_talents(view, record)
	local call_ok, plan, err = pcall(Import.force_plan, view, record, talent_import_dependencies())
	if not call_ok then
		mod:error("force-import preview failed unexpectedly: %s", tostring(plan))
		return nil, "internal error while checking which talents can be imported"
	end
	return plan, err
end

TalentImportUI.init({
	plan = function(view, record, scope, selections)
		local plan = {record = record, scope = scope}
		if scope ~= "equipment" then
			local ok, selected, err = pcall(Import.plan, view, record, talent_import_dependencies())
			if not ok then return nil, tostring(selected) end
			if not selected then
				local forced, force_error = mod.preview_force_talents(view, record)
				if not forced then return nil, force_error or err end
				plan.force, plan.talents = true, forced
			else
				plan.talents = {selected = selected}
			end
		end
		if scope ~= "talents" then
			local ok, equipment, err = pcall(EquipmentImport.plan, view, record, selections)
			if not ok then
				mod:error("equipment preview failed: %s", tostring(equipment))
				return nil, mod:localize("equipment_import_failed")
			end
			if not equipment then return nil, mod:localize(err) end
			plan.equipment = equipment
		end
		return plan
	end,
	apply_plan = function(view, plan, done)
		local function apply_talents(equipment_report)
			if plan.scope ~= "equipment" then
				local ok, result, report = mod.apply_saved_talents(view, plan.record, plan.force)
				if not ok then done(false, result, equipment_report) return end
				if plan.force then
					mod.notify_user("talent_import_force_success", false, tostring(Names.shown(mod, result)),
						report.applied, report.skipped, report.adjusted)
				else
					mod.notify_user("talent_import_success", false, tostring(Names.shown(mod, result)))
				end
			end
			done(true, nil, equipment_report)
		end
		-- Check talents again before starting persistent mark changes.
		if plan.scope ~= "equipment" then
			local ok, selected, err = pcall(plan.force and Import.force_plan or Import.plan,
				view, plan.record, talent_import_dependencies())
			if not ok or not selected then
				mod:error("talent import recheck failed (force=%s): %s",
					tostring(plan.force == true), tostring(err or selected))
				done(false, tostring(err or selected)) return
			end
			if plan.force and (selected.applied ~= plan.talents.applied
				or selected.skipped ~= plan.talents.skipped
				or selected.adjusted ~= plan.talents.adjusted) then
				mod:error("talent import recheck failed: force preview changed "
					.. "(applied %s -> %s, skipped %s -> %s, tier changes %s -> %s)",
					tostring(plan.talents.applied), tostring(selected.applied),
					tostring(plan.talents.skipped), tostring(selected.skipped),
					tostring(plan.talents.adjusted), tostring(selected.adjusted))
				done(false, mod:localize("equipment_import_changed")) return
			end
		end
		if plan.equipment then
			local ok, err = pcall(EquipmentImport.apply, view, plan.equipment,
				function(applied, reason, report)
					if not applied then
						done(false, mod:localize(reason), report)
						return
					end
					apply_talents(report)
				end)
			if not ok then
				mod:error("equipment import failed: %s", tostring(err))
				done(false, mod:localize("equipment_import_failed"))
			end
		else
			apply_talents()
		end
	end,
})

mod:add_global_localize_strings({
	loc_what_loadout_saved_builds_title = { en = "Saved Build Library" },
})
mod:add_require_path("what_loadout/scripts/mods/what_loadout/ui/views/builds_view/builds_view")
mod:register_view({
	view_name = "what_loadout_builds_view",
	view_settings = {
		init_view_function = function()
			return true
		end,
		class = "WhatLoadoutBuildsView",
		disable_game_world = false,
		display_name = "loc_what_loadout_saved_builds_title",
		game_world_blur = 1.1,
		load_always = true,
		load_in_hub = true,
		package = "packages/ui/views/options_view/options_view",
		path = "what_loadout/scripts/mods/what_loadout/ui/views/builds_view/builds_view",
		state_bound = true,
		enter_sound_events = { "wwise/events/ui/play_ui_enter_short" },
		exit_sound_events = { "wwise/events/ui/play_ui_back_short" },
		wwise_states = { options = "ingame_menu" },
	},
	view_transitions = {},
	view_options = {
		close_all = true,
		close_previous = true,
	},
})

-- Read-only previews open the talent view without its normal inventory parent.
mod:hook("TalentBuilderView", "init", function(func, self, settings, context)
	func(self, settings, context)

	if context and context.what_loadout_preview then
		mod._talent_preview_active = true
		self._allow_close_hotkey = false
		self._pass_input = false
		self._pass_draw = true
	end
end)

mod:hook("TalentBuilderView", "update", function(func, self, dt, t, input_service)
	local preview = self._context and self._context.what_loadout_preview == true
	local import_open = self._wl_import_open == true
	if not preview and not import_open then
		return func(self, dt, t, input_service)
	end

	local back_pressed = input_service and type(input_service.get) == "function"
		and input_service:get("back")
	if back_pressed then
		local consumed_back = import_open and TalentImportUI.update(self, input_service)

		if consumed_back and type(input_service.null_service) == "function" then
			input_service = input_service:null_service()
		elseif preview then
			local popup_open = type(self._is_handling_popup_window) == "function"
				and self:_is_handling_popup_window()

			if TalentPreview.should_close(self._context, input_service, popup_open) then
				mod._preview_back_suppress_frames = 30
				Managers.ui:close_view(self.view_name, true)

				return
			end
		end
	end

	return func(self, dt, t, input_service)
end)

mod:hook_safe("TalentBuilderView", "on_enter", function(self)
	TalentImportUI.on_enter(self)
	local warning = self._context and self._context.what_loadout_tree_warning
	if warning then mod.notify_user("wl_tree_warning_" .. warning, true) end
end)

mod:hook("TalentBuilderView", "draw", function(func, self, ...)
	TalentImportUI.prepare_draw(self)
	return func(self, ...)
end)

mod:hook("InventoryBackgroundView", "can_exit", function(func, self, ...)
	if self._wl_equipment_busy then return false end
	return func(self, ...)
end)

mod:hook("TalentBuilderView", "_is_handling_popup_window", function(func, self)
	return TalentImportUI.is_open(self) or func(self)
end)

mod:hook("TalentBuilderView", "_allowed_node_input", function(func, self)
	if TalentImportUI.blocks_node_input(self) then
		return false
	end

	return func(self)
end)

mod:hook_safe("TalentBuilderView", "_update_button_statuses", function(self)
	TalentImportUI.update_button_status(self)
end)

mod:hook_safe("TalentBuilderView", "on_exit", function(self)
	TalentImportUI.on_exit(self)

	if self._context and self._context.what_loadout_preview then
		mod._talent_preview_active = false
		mod._preview_return_pending = true
	end
end)

function mod.on_all_mods_loaded()
	local other = get_mod("what_stats")
	if other then Theme.use_palette(other.what_theme) end
	NameHooks.install(mod, Names)
end

function mod.on_setting_changed(setting_id)
	if ThemeSettings.changed(mod, ThemeDefaults, setting_id, "what_loadout") then
		Theme.set_ui_colors(ThemeSettings.colors(mod))
	end
	NameHooks.setting_changed(mod, Names, setting_id)
end

function mod.on_unload(exit_game)
	mod._talent_preview_active = false
	mod._build_import_pending = nil
	EquipmentImport.on_unload()
	TalentImportUI.on_unload(exit_game)
	if type(EndScreen.release_all) == "function" then EndScreen.release_all() end
	if type(InGame.release_all) == "function" then InGame.release_all() end
	if release_lobby_widgets then release_lobby_widgets() end
	HubInput.close()
	remove_hub_element()
end

function mod.on_disabled()
	mod._talent_preview_active = false
	mod._build_import_pending = nil
	EquipmentImport.on_unload()
	TalentImportUI.on_unload(false)
	HubInput.close()
end

function mod.open_saved_builds()
	if Managers.ui:view_active("what_loadout_builds_view") then
		Managers.ui:close_view("what_loadout_builds_view")
	else
		Managers.ui:open_view("what_loadout_builds_view")
	end
end

function mod.open_saved_build_import(record)
	local player = Managers.player and Managers.player:local_player(1)
	local profile = player and player:profile()
	if not profile or not record or not record.player then
		mod.notify_user("build_import_launch_failed", false)
		return
	end
	mod._preview_return_pending = false
	mod._build_import_pending = {record = record, character_id = profile.character_id, elapsed = 0}
	Managers.ui:close_view("what_loadout_builds_view")
	if not Managers.ui:view_active("inventory_background_view") then
		local ok, opened = pcall(Managers.ui.open_view, Managers.ui,
			"inventory_background_view", nil, nil, nil, nil, {player = player})
		if not ok or opened == false then
			mod._build_import_pending = nil
			mod.notify_user("build_import_launch_failed", false)
		end
	end
end

local function update_build_import(dt)
	local pending = mod._build_import_pending
	if not pending then return end
	pending.elapsed = pending.elapsed + (tonumber(dt) or 0)
	local ui = Managers.ui
	local root = ui and ui:view_instance("inventory_background_view")
	local player = Managers.player and Managers.player:local_player(1)
	local profile = player and player:profile()
	if pending.elapsed > 30 or not profile or profile.character_id ~= pending.character_id
		or root and (root._destroyed or root._is_readonly or root._is_own_player ~= true) then
		mod._build_import_pending = nil
		mod.notify_user("build_import_launch_failed", false)
		return
	end
	if not root or not root:is_inventory_synced() then return end
	if not pending.switched then
		local index
		for i, settings in ipairs(root._views_settings or {}) do
			if settings.view_name == "talent_builder_view" then index = i break end
		end
		if not index then
			mod._build_import_pending = nil
			mod.notify_user("build_import_launch_failed", false)
			return
		end
		root:_force_select_panel_index(index)
		-- The tab may already be selected while its child is still opening.
		if root._active_view ~= "talent_builder_view" then return end
		pending.switched = true
		return
	end
	local view = ui:view_instance("talent_builder_view")
	if view and not view._destroyed and view._context and view._context.parent == root
		and view._widgets_by_name and view._widgets_by_name.wl_import_button
		and view:get_active_layout() then
		mod._build_import_pending = nil
		TalentImportUI.open_record(view, pending.record)
	end
end


mod:command("wl_dump_all", mod:localize("wl_command_dump_all"), function()
	local ok, written, path, save_error = pcall(Dump.all, mod, Profile, Json.encode, persist_builds)

	if not ok then
		mod:error("build export failed: %s", tostring(written))
		mod.notify_user("wl_command_export_failed", false)
	elseif save_error then
		mod.notify_user("wl_command_export_file_failed", false, tostring(save_error))
	end
end)

mod:command("wl_export_path", mod:localize("wl_command_export_path"), function()
	local path, err = BuildFile.path()

	mod:echo(mod:localize("wl_command_export_path_result", tostring(path or err)))
end)

local reported_failure = false

mod:command("wl_debug", mod:localize("wl_command_debug"), function(topic)
	topic = string.lower(tostring(topic or ""))
	if topic == "assets" then
		pcall(Dump.weapon_assets, mod, Profile)
		return
	elseif topic ~= "geometry" then
		mod:echo(mod:localize("wl_command_debug_usage"))
		return
	end
	mod:echo("what_loadout: card=%dx%d talent=%dx%d band=%dx%d lobby_y=%s end_y=%s", CARD_WIDTH, CARD_HEIGHT, CARD_WIDTH, TALENT_CARD_HEIGHT, CARD_WIDTH, BAND_HEIGHT, tostring(mod:get("lobby_nudge_y")), tostring(mod:get("end_nudge_y")))

	local card = Widgets.weapon_card_passes({ name = "probe", rating = 1, rarity = 4, stats = {}, blessings = {}, perks = {} }, CARD_WIDTH, 0, CARD_HEIGHT)

	for i = 1, #card do
		local pass = card[i]

		if pass.pass_type == "text" then
			mod:echo("  %-14s y=%-4d h=%-4d w=%-4d font=%d", pass.style_id, pass.style.offset[2], pass.style.size[2], pass.style.size[1], pass.style.font_size)
		end
	end
end)

-- The Lua arena is independent of system memory; report a time series, not one sample.
local heap_countdown = 0
local heap_last = 0
local HEAP_SAMPLE_SECONDS = 30

local function heap_mb()
	return collectgarbage("count") / 1024
end

-- The engine allocator reports committed, used, and peak heap values.
local function lua_heap_allocator_line()
	local application = rawget(_G, "Application")

	if not application or type(application.memory_tree) ~= "function" then
		return nil
	end

	local ok, tree = pcall(application.memory_tree, 2, " ", 0)

	if not ok or type(tree) ~= "string" then
		return nil
	end

	for line in string.gmatch(tree .. "\n", "([^\n]*)\n") do
		if string.match(line, "^%s*lua_heap%s") then
			line = string.gsub(line, "^%s+", "")

			return (string.gsub(line, "%%", "percent"))
		end
	end

	return nil
end

local function requested_lua_heap_mb()
	local application = rawget(_G, "Application")

	if not application or type(application.argv) ~= "function" then
		return nil
	end

	local args = { application.argv() }

	for i = 1, #args do
		local argument = tostring(args[i])
		local inline = string.match(argument, "^%-%-lua%-heap%-mb%-size=(%d+)$")

		if inline then
			return tonumber(inline)
		end

		if argument == "--lua-heap-mb-size" then
			return tonumber(args[i + 1])
		end
	end

	return nil
end

local function log_heap_allocator(label)
	local line = lua_heap_allocator_line()

	if line then
		mod:info("%s Lua allocator [Committed / Used / Percent / Peak]: %s", label, line)
	else
		mod:info("%s Lua allocator unavailable; Lua GC reports %.1f MB used", label, heap_mb())
	end
end

local function log_heap_ceiling_request(label)
	local requested_mb = requested_lua_heap_mb()

	if requested_mb then
		mod:info("%s Lua heap ceiling requested by process arguments: %d MB", label, requested_mb)
	else
		mod:info("%s Lua heap ceiling argument absent; engine default applies", label)
	end
end

mod:command("wl_mem", mod:localize("wl_command_memory"), function()
	local mb = heap_mb()
	local ours = 0
	local managers = rawget(_G, "Managers")
	local ui = managers and managers.ui
	local ok, view = pcall(ui.view_instance, ui, "lobby_view")
	local slots = ok and view and view._spawn_slots

	for i = 1, #(slots or {}) do
		ours = ours + #(slots[i].wl_widgets or {})
	end

	mod:echo("what_loadout: lua heap %.1f MB used, our lobby widgets %d", mb, ours)
	log_heap_ceiling_request("Manual")
	log_heap_allocator("Manual")
end)

local heap_startup_logged = false

function mod.update(dt)
	update_notifications()
	update_build_import(dt)
	HubInput.update()
	local suppress_frames = mod._preview_back_suppress_frames
	if suppress_frames and suppress_frames > 0 then
		local managers = rawget(_G, "Managers")
		local ui = managers and managers.ui
		local input_service = ui and type(ui.input_service) == "function"
			and ui:input_service() or nil
		local pressed = false
		if input_service and type(input_service.get) == "function" then
			local ok, value = pcall(input_service.get, input_service, "back")
			pressed = ok and value == true
		end
		-- The view handler can consume the key before this service observes it, so retain a short grace period.
		mod._preview_back_suppress_frames = pressed and 20 or suppress_frames - 1
	end

	-- Restore the library after preview teardown for older UI stacks that close it during preview launch.
	if mod._preview_return_pending then
		local managers = rawget(_G, "Managers")
		local ui = managers and managers.ui
		local active = false

		if ui and type(ui.view_active) == "function" then
			local ok, value = pcall(ui.view_active, ui, "talent_builder_view")
			active = ok and value == true
		end

		if ui and not active then
			local already_open = false

			if type(ui.view_active) == "function" then
				local ok, value = pcall(ui.view_active, ui, "what_loadout_builds_view")
				already_open = ok and value == true
			end

			if already_open then
				mod._preview_return_pending = false
			elseif type(ui.open_view) == "function" then
				local ok, opened = pcall(ui.open_view, ui, "what_loadout_builds_view")

				if ok and opened == true then
					mod._preview_return_pending = false
				end
			end
		end
	end

	if mod:get("log_lua_heap") == false then
		return
	end

	if not heap_startup_logged then
		heap_startup_logged = true
		log_heap_ceiling_request("Startup")
		log_heap_allocator("Startup")
	end

	heap_countdown = heap_countdown - (tonumber(dt) or 0)

	if heap_countdown > 0 then
		return
	end

	heap_countdown = HEAP_SAMPLE_SECONDS

	local mb = heap_mb()

	mod:info("lua heap %.1f MB (%+.1f since last sample)", mb, mb - heap_last)

	heap_last = mb
end

local function show_curio_band()
	return mod:get("curio_band_visibility") ~= false
end

function mod.stats_loadout_snapshot(profile)
	local curios = Curios.read(profile and profile.loadout, Profile.rating, Profile.trait_name, Profile.trait_description)
	return Profile.card_snapshot(profile, curios)
end

-- Older What Stats snapshots contain the pre-source curio constants.  Their
-- companion build still has the original trait ids, so reconstruct the curio
-- rows from the game's localized descriptions when a saved card is opened.
function mod.stats_repair_loadout_snapshot(loadout, build)
	if type(loadout) ~= "table" or type(build) ~= "table"
			or type(build.player) ~= "table" then
		return loadout
	end

	local curios = Curios.read_saved_player(build.player, Profile.trait_name,
		Profile.trait_description)

	if curios then
		loadout.curios = curios
	end

	local player = build.player
	if type(Profile.read_saved_talents) == "function" then
		local talents, icons, descriptions = Profile.read_saved_talents(player)

		if type(icons) == "table" and next(icons) ~= nil then
			loadout.talent_icons = icons
		end

		if type(descriptions) == "table" and next(descriptions) ~= nil then
			loadout.talent_descriptions = descriptions
		end

		if type(loadout.talents) ~= "table" or next(loadout.talents) == nil then
			loadout.talents = talents
		end
	end

	return loadout
end

-- Capture complete builds for standalone card saves and optional What Stats
-- history. Stats keeps this beside its compact card snapshot for later import.
function mod.stats_build_snapshot(profile)
	local record = Dump.build_record(profile, Profile)
	local player = type(record) == "table" and record.player
	local weapons = type(player) == "table" and player.weapons
	if type(weapons) ~= "table" or type(weapons.melee) ~= "table"
			or type(weapons.ranged) ~= "table" then
		return nil
	end
	return record
end

function mod.stats_saved_build_profile(record)
	local player = type(record) == "table" and record.player
	if type(player) ~= "table" then return nil end
	local ok, profile = pcall(Dump.saved_profile, player, Profile)
	if not ok then
		mod:info("saved build profile unavailable: %s", tostring(profile))
		return nil
	end
	return profile
end

function mod.saved_build_warning(record)
	local player = type(record) == "table" and record.player
	if type(player) ~= "table" then return nil end
	local ok, archetypes = pcall(require, "scripts/settings/archetype/archetypes")
	local archetype = ok and archetypes[player.archetype]
	local loaded, layout = false, nil
	if archetype and archetype.talent_layout_file_path then
		loaded, layout = pcall(require, archetype.talent_layout_file_path)
	end
	local status = TalentCompatibility.status(player, archetype, loaded and layout or nil)
	return status ~= "current" and NotificationI18n.text("wl_tree_warning_" .. status) or nil
end

-- Individual card saves and What Stats use the same library merge path as
-- /wl_dump_all, deduplicating identical builds but retaining distinct loadouts.
function mod.stats_save_build(record)
	if type(record) ~= "table" or record.format ~= Dump.EXPORT_FORMAT
			or tonumber(record.version) ~= Dump.EXPORT_VERSION
			or type(record.player) ~= "table" then
		return false, "captured build is incomplete"
	end

	local records, path, save_error, outcome = persist_builds({ record })

	if not records then
		return false, tostring(save_error or path or "could not save build")
	end

	return true, outcome and outcome.added == true,
		tostring(record.player.name or "Unknown"), #records, path
end

function mod.stats_extra_levels(profile)
	local get = rawget(_G, "get_mod")
	if type(get) ~= "function" then return nil, "absent" end
	local ok, other = pcall(get, "true_level")
	if not ok or type(other) ~= "table" or type(other.get_true_levels) ~= "function" then
		return nil, "absent"
	end
	if type(other.is_enabled) == "function" then
		local enabled_ok, enabled = pcall(other.is_enabled, other)
		if not enabled_ok or enabled == false then return nil, "absent" end
	end
	-- Keep profiles pending until character data is available.
	if type(profile) ~= "table" then return nil, "pending" end
	local character_id = profile.character_id
	if character_id == nil then return nil, "pending" end
	local level_ok, levels = pcall(other.get_true_levels, character_id)
	if not level_ok or type(levels) ~= "table" then return nil, "pending" end
	-- Prestige derives from accumulated levels after the level cap is reached.
	local level = tonumber(levels.true_level) or tonumber(levels.current_level)
	local prestige = tonumber(levels.prestige)
	local havoc_rank = tonumber(levels.havoc_rank)
	-- Treat a cache without level fields as pending.
	if level == nil and prestige == nil and havoc_rank == nil then
		return nil, "pending"
	end
	return {
		level = level,
		prestige = prestige,
		havoc_rank = havoc_rank,
	}, "ready"
end

-- Token for invalidating cards when True Level data changes.
function mod.stats_extra_levels_signature(profile)
	local levels, status = mod.stats_extra_levels(profile)

	if type(levels) ~= "table" then
		return tostring(status or "pending") .. ":" .. Theme.revision()
	end

	return table.concat({
		"ready",
		tostring(Theme.revision()),
		tostring(levels.level),
		tostring(levels.prestige),
		tostring(levels.havoc_rank),
	}, ":")
end

local function level_icon(setting)
	local get = rawget(_G, "get_mod")
	if type(get) ~= "function" then return "" end
	local ok, other = pcall(get, "true_level")
	if not ok or type(other) ~= "table" or type(other.get) ~= "function" then return "" end
	local icon_ok, icon = pcall(other.get, other, setting)
	return icon_ok and type(icon) == "string" and icon or ""
end

-- Shared by the lobby, the end screen, and the What Stats tooltip so a live
-- profile and a networked loadout produce the same badges on the same card.
function mod.build_loadout_for_profile(profile)
	local loadout = mod.stats_loadout_snapshot(profile)
	if not loadout then return nil end

	local base_level = type(profile) == "table" and tonumber(profile.current_level) or nil
	if base_level ~= nil then
		loadout.level = base_level
	end

	local levels = mod.stats_extra_levels(profile)
	if levels then
		if levels.level ~= nil then loadout.level = levels.level end
		if levels.prestige ~= nil then loadout.prestige = levels.prestige end
		if levels.havoc_rank ~= nil then loadout.havoc_rank = levels.havoc_rank end
	end
	return loadout
end

local logged_build_unknowns = {}

function mod.stats_loadout_tooltip(loadout, width, ui_renderer, player_name, build, render_options)
	if type(loadout) ~= "table" then return {}, 0 end
	mod.stats_repair_loadout_snapshot(loadout, build)
	local card_width = tonumber(width) or CARD_WIDTH
	-- Build against the inset width so text fitting and all section edges
	-- agree before the dossier places them inside its decorative frame.
	local content_width = math.max(1, card_width - Widgets.DOSSIER_INSET * 2)
	local talent_options = FULL_CARD_RENDER_OPTIONS.talent
	if type(render_options) == "table" and type(render_options.talent) == "table" then
		talent_options = render_options.talent
	end
	local talent_height = Widgets.talent_card_height(talent_options)
	local sections = {}
	local weapons = {loadout.melee, loadout.ranged}
	local prefixes = {"m_", "r_"}
	for i = 1, 2 do
		local weapon = weapons[i]
		Profile.refresh_weapon_perks(weapon)
		Profile.refresh_weapon_blessings(weapon)
		local weapon_passes, weapon_tooltips = Widgets.weapon_card_passes(weapon, content_width, 0,
			CARD_HEIGHT, ui_renderer, true, nil, nil, nil, nil, true, {
				show_blessing_summaries = mod:get("show_blessing_summaries") ~= false,
				auto_fit_long_blessing_names = mod:get("auto_fit_long_blessing_names") ~= false,
				truncate_long_blessing_names = mod:get("truncate_long_blessing_names") == true,
				show_tooltips = talent_options.show_tooltips ~= false,
			})
		sections[#sections + 1] = {
			prefix = prefixes[i], height = CARD_HEIGHT,
			passes = weapon_passes, tooltip_groups = weapon_tooltips,
		}
	end
	if mod:get("show_talent_card") ~= false then
		local talent_passes, tooltip_groups = Widgets.talent_card_passes(loadout.talents, content_width, 0,
			talent_height, ui_renderer, true, nil, loadout.talent_icons,
			loadout.talent_descriptions, talent_options)
		sections[#sections + 1] = {
			prefix = "t_", height = talent_height,
			passes = talent_passes,
			tooltip_groups = tooltip_groups,
		}
	end
	if show_curio_band() and type(loadout.curios) == "table" then
		local flat = {}
		for i = 1, #loadout.curios do
			for j = 1, #(loadout.curios[i].bonuses or {}) do
				flat[#flat + 1] = loadout.curios[i].bonuses[j]
			end
		end
		local totals = mod:get("show_curio_total") ~= false and Curios.combine(flat) or nil
		local passes, height = Widgets.curio_band_passes(loadout.curios, totals,
			content_width, Curios.as_display, Curios.single_display, Curios.combine, true)
		sections[#sections + 1] = {prefix = "c_", passes = passes, height = height}
	end
	local shown_name = player_name
	if shown_name then
		local extra = {}
		local level_entry
		if mod:get("dossier_level_style") == "level" then
			level_entry = {value = loadout.level, setting = "level_icon"}
		elseif tonumber(loadout.prestige) ~= nil then
			level_entry = {value = loadout.prestige, setting = "prestige_level_icon"}
		else
			-- True Level has no prestige field before the first level cap.
			level_entry = {value = loadout.level, setting = "level_icon"}
		end
		local badges = level_entry and {level_entry} or {}
		if mod:get("show_havoc_rank_badge") ~= false then
			badges[#badges + 1] = {value = loadout.havoc_rank, setting = "havoc_rank_icon"}
		end
		for _, entry in ipairs(badges) do
			if tonumber(entry.value) then
				local icon = level_icon(entry.setting)
				extra[#extra + 1] = string.format("%d%s", entry.value,
					icon ~= "" and (" " .. icon) or "")
			end
		end
		if #extra > 0 then shown_name = shown_name .. "  " .. table.concat(extra, "  ") end
	end
	local passes, height, tooltip_groups = Widgets.dossier_passes({
		name = shown_name,
		name_hotspot = render_options and render_options.name_hotspot,
		archetype = loadout.archetype and string.upper(loadout.archetype) or nil,
		archetype_icon = loadout.archetype_icon,
		}, sections, card_width, ui_renderer)
	local build_profile = render_options and render_options.build_profile
	if shown_name and render_options and render_options.name_hotspot and build_profile then
		tooltip_groups[#tooltip_groups + 1] = {
			key = "build_summary", hotspot_id = "wl_crest_hotspot",
			type_title = NotificationI18n.text("wl_build_summary"),
			revision = function() return BuildStats.signature(build_profile) end,
			summary = function()
				local summary = BuildStats.summary(build_profile, nil, Profile)
				local missing = table.concat(summary.missing or {}, ", ")
				local log_key = tostring(shown_name) .. "|" .. missing
				if missing ~= "" and not logged_build_unknowns[log_key] then
					logged_build_unknowns[log_key] = true
					mod:info("build summary for %s has unknown values: %s", tostring(shown_name), missing)
				end
				return summary
			end,
		}
	end

	return passes, height, tooltip_groups
end

-- Shared native popup helpers for consumers such as the stats board.
mod.create_loadout_detail_tooltip = Widgets.create_talent_tooltip
mod.position_loadout_detail_tooltip = Widgets.position_talent_tooltip

local function release_widgets(view, spawn_slot)
	if view then
		lobby_views[view] = true
	end

	local owned = spawn_slot and spawn_slot.wl_widgets

	if not owned then
		return
	end

	local renderer = view and view._ui_renderer or spawn_slot.wl_renderer
	local owned_set = {}

	for i = 1, #owned do
		local widget = owned[i]
		owned_set[widget] = true
		BuildSave.cancel(widget)

		if view and type(view._unregister_widget_name) == "function" and widget.name then
			pcall(view._unregister_widget_name, view, widget.name)
		end
	end
	UI.destroy_widgets(UIWidget, renderer, owned)

	local weapon_widgets = spawn_slot.weapon_widgets
	if weapon_widgets then
		for i = #weapon_widgets, 1, -1 do
			if owned_set[weapon_widgets[i]] then table.remove(weapon_widgets, i) end
		end
	end

	spawn_slot.wl_widgets = nil
	spawn_slot.wl_card_widget = nil
	spawn_slot.wl_level_signature = nil
	spawn_slot.wl_profile = nil
	spawn_slot.wl_renderer = nil
end

release_lobby_widgets = function()
	for view in pairs(lobby_views) do
		for i = 1, #(view._spawn_slots or {}) do
			release_widgets(view, view._spawn_slots[i])
		end
		if type(view._reset_loadout_widgets_navigation) == "function" then
			pcall(view._reset_loadout_widgets_navigation, view)
		end
		if type(view._update_loadout_widgets_for_navigation) == "function" then
			pcall(view._update_loadout_widgets_for_navigation, view)
		end

		lobby_views[view] = nil
	end
end

local function set_lobby_dossier_visibility(view, visible)
	if not view then
		return
	end

	view._wl_show_dossier = visible == true

	for i = 1, #(view._spawn_slots or {}) do
		local slot = view._spawn_slots[i]
		local native_weapons = slot and slot.weapon_widgets

		if native_weapons then
			for j = 1, #native_weapons do
				local widget = native_weapons[j]
				local is_dossier = widget == slot.wl_card_widget

				if widget and widget.content then
					widget.content.visible = is_dossier and view._show_weapons and view._wl_show_dossier

					if not is_dossier then
						widget.content.visible = view._show_weapons and not view._wl_show_dossier
					end
				end
			end
		end
	end
end

mod:hook("LobbyView", "_setup_weapon_widgets", function(func, self, spawn_slot)
	if not mod:is_enabled() then
		return func(self, spawn_slot)
	end

	local ok, err = pcall(function()
		-- Let the native setup maintain its page/model bookkeeping first. Keep its
		-- two weapon widgets in the list because native navigation relies on their
		-- content.slot fields; the combined dossier is appended after them.
		local native_ok, native_err = pcall(func, self, spawn_slot)
		if not native_ok then error(native_err) end
		local player = spawn_slot and spawn_slot.player
		local profile = player and player:profile()
		local loadout = mod.build_loadout_for_profile(profile)

		if not loadout then
			return
		end

		-- _unregister_widget_name does not free custom render resources.
		release_widgets(self, spawn_slot)
		spawn_slot.wl_widgets = {}

		local function add(name_suffix, passes, height, y, scenegraph_id, widget_width)
			if #passes == 0 then
				return nil
			end

			local name = string.format("wl_%s_%s", name_suffix, tostring(spawn_slot.index))
			local definition = UIWidget.create_definition(passes, scenegraph_id or "loadout", nil,
				{ widget_width or CARD_WIDTH, height })
			local widget = self:_create_widget(name, definition)
			widget.wl_talent_tooltip = scenegraph_id == "screen"
			widget.wl_tooltip_width = widget.wl_talent_tooltip and (widget_width or CARD_WIDTH) or nil
			widget.wl_tooltip_height = widget.wl_talent_tooltip and height or nil

			widget.original_offset = { 0, y, LOBBY_LOADOUT_Z }
			widget.offset = { 0, y, LOBBY_LOADOUT_Z }

			if scenegraph_id then
				widget.offset = { 0, 0, LOBBY_LOADOUT_Z + 30 }
			else
				spawn_slot.weapon_widgets[#spawn_slot.weapon_widgets + 1] = widget
			end

			spawn_slot.wl_widgets[#spawn_slot.wl_widgets + 1] = widget

			return widget
		end

		local named, player_name = pcall(Names.real, player.name, player)
		player_name = named and Names.shown(mod, player_name, type(profile) == "table" and profile.gender or nil) or nil
		local passes, height, tooltip_groups = mod.stats_loadout_tooltip(loadout, CARD_WIDTH,
			self._ui_renderer, player_name, nil, { name_hotspot = true, build_profile = profile })

		local bottom = LOBBY_BOTTOM + (tonumber(mod:get("lobby_nudge_y")) or 0)

		local card_widget = add("dossier", passes, height, bottom - height)
		spawn_slot.wl_card_widget = card_widget
		BuildSave.bind(card_widget, profile, player_name)

		local tooltip = Widgets.create_talent_tooltip(
			string.format("wl_talent_tooltip_%s", tostring(spawn_slot.index)), card_widget, tooltip_groups)
		if tooltip then
			spawn_slot.wl_widgets[#spawn_slot.wl_widgets + 1] = tooltip
		end

		spawn_slot.wl_level_signature = mod.stats_extra_levels_signature(profile)
		spawn_slot.wl_profile = profile
	end)

	if not ok then
		if not reported_failure then
			reported_failure = true

			mod:error("card build failed, falling back to vanilla: %s", tostring(err))
			mod.notify_user("wl_command_card_failed", false)
		end

		return func(self, spawn_slot)
	end
end)

-- The vanilla lobby has two states, weapons and talents.  What Loadout adds a
-- dossier state without replacing either native state: dossier -> weapons ->
-- talents -> dossier.
mod:hook("LobbyView", "cb_on_loadout_pressed", function(func, self, ...)
	if self._wl_show_dossier then
		set_lobby_dossier_visibility(self, false)
		self:_reset_loadout_widgets_navigation()
		self:_update_loadout_widgets_for_navigation()
		return
	end

	local result = func(self, ...)

	if self._show_weapons then
		set_lobby_dossier_visibility(self, true)
	else
		set_lobby_dossier_visibility(self, false)
	end

	return result
end)

mod:hook_safe("LobbyView", "_set_weapons_visibility", function(self)
	set_lobby_dossier_visibility(self, self._wl_show_dossier)
end)

-- Retry delayed True Level data while lobby cards are visible.
local lobby_level_refresh_timer = 0
local LOBBY_LEVEL_REFRESH_INTERVAL = 0.25

mod:hook_safe("LobbyView", "update", function(self, dt)
	if not mod:is_enabled() then
		lobby_level_refresh_timer = 0
		return
	end

	if not self._show_weapons then
		lobby_level_refresh_timer = 0
		return
	end

	lobby_level_refresh_timer = lobby_level_refresh_timer - (tonumber(dt) or 0)

	if lobby_level_refresh_timer > 0 then
		return
	end

	lobby_level_refresh_timer = LOBBY_LEVEL_REFRESH_INTERVAL

	for i = 1, #(self._spawn_slots or {}) do
		local slot = self._spawn_slots[i]
		local player = slot and slot.player

		if slot and slot.occupied and player and slot.wl_widgets then
			local profile_ok, profile = pcall(player.profile, player)

			if profile_ok then
				local signature = mod.stats_extra_levels_signature(profile)

				-- Remote profiles are replaced on sync; the engine only rebuilds
				-- this card when weapons change, so talent/curio updates need this.
				if signature ~= slot.wl_level_signature or profile ~= slot.wl_profile then
					pcall(self._setup_weapon_widgets, self, slot)
				end
			end
		end
	end
end)

-- Native LobbyView keeps talent tooltips in a separate screen-level widget and
-- recalculates its position from the hovered card. Do the same for the shared
-- What Loadout dossier so the popup never clips inside the card widget.
mod:hook_safe("LobbyView", "_draw_widgets", function(self, dt, t, input_service, ui_renderer)
	for i = 1, #(self._spawn_slots or {}) do
		local slot = self._spawn_slots[i]
		if slot and slot.wl_widgets then slot.wl_renderer = ui_renderer end
	end

	if not self._world_initialized or not self._show_weapons then
		return
	end
	for i = 1, #(self._spawn_slots or {}) do
		local slot = self._spawn_slots[i]
		local card_widget = slot and slot.wl_widgets and slot.wl_widgets[1]

		for _, tooltip in ipairs(slot and slot.wl_widgets or {}) do
			if slot.occupied and tooltip ~= card_widget and tooltip.wl_talent_tooltip then
				Widgets.position_talent_tooltip(self, card_widget, tooltip)
				UIWidget.draw(tooltip, ui_renderer)
			end
		end
	end
end)


-- Use the Loadout callback so vanilla rebuilds its gamepad navigation state.
local function reveal_loadout(view)
	if not view then
		return
	end

	if mod:get("auto_show_loadout") == false then
		set_lobby_dossier_visibility(view, false)

		return
	end

	if view._show_weapons then
		set_lobby_dossier_visibility(view, true)

		return
	end

	pcall(view.cb_on_loadout_pressed, view)
end

mod:hook_safe("LobbyView", "on_enter", function(self)
	if mod:is_enabled() then
		reveal_loadout(self)
	end
end)

-- Hot reload does not re-enter the lobby view, so rebuild its cards explicitly.
local function rebuild_open_lobby()
	local managers = rawget(_G, "Managers")
	local ui = managers and managers.ui

	if not ui then
		return
	end

	local ok, view = pcall(ui.view_instance, ui, "lobby_view")
	local slots = ok and view and view._spawn_slots

	for i = 1, #(slots or {}) do
		pcall(view._setup_weapon_widgets, view, slots[i])
	end

	if slots then
		reveal_loadout(view)
	end
end

rebuild_open_lobby()

mod:hook_safe("LobbyView", "_destroy_spawn_slots", function(self)
	local spawn_slots = self._spawn_slots

	if not spawn_slots then
		return
	end

	for i = 1, #spawn_slots do
		release_widgets(self, spawn_slots[i])
	end
end)
