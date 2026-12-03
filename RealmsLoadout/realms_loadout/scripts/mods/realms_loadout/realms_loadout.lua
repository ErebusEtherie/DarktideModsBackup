local mod = get_mod("realms_loadout")

local ProfileUtils = require("scripts/utilities/profile_utils")
local UISoundEvents = require("scripts/settings/ui/ui_sound_events")
local WwiseGameSyncSettings = require("scripts/settings/wwise_game_sync/wwise_game_sync_settings")
local Storage = mod:io_dofile("realms_loadout/scripts/mods/realms_loadout/storage")
local WeaponCatalog = mod:io_dofile("realms_loadout/scripts/mods/realms_loadout/weapon_catalog")


-- DMF uses the module path as the source name when loading Realms scripts.
local function called_from_realms(path)
  for level = 2, 12 do
    local info = debug.getinfo(level, "S")

    if not info then
      return false
    end

    local source = info.source

    if type(source) == "string" and source:find(path, 1, true) then
      return true
    end
  end

  return false
end

local realms_profile_updates = "Realms/scripts/mods/Realms/core/profile_updates"
mod:hook("Characters", "fetch_account_character", function(func, self, ...)
  if Storage.official_read_expected() and called_from_realms(realms_profile_updates) then
    return Storage.read_for_official_notification(func, self, ...)
  end
  return func(self, ...)
end)

mod:hook_safe("ProfileSynchronizerHost", "profile_changed", function(sync, peer, id)
  Storage.official_notification(sync, peer, id)
end)
mod:hook_safe("ConnectionManager", "send_rpc_server", function(_, rpc, id)
  if rpc == "rpc_notify_profile_changed" then Storage.official_notification(nil, nil, id) end
end)
mod:hook_safe("DMFMod", "error", function(owner, format, reason)
  if Storage.pending_official_open and format == "%s" and owner == get_mod("Realms")
    and called_from_realms(realms_profile_updates) then
    Storage.official_refresh_failed(reason)
  end
end)

mod:hook(ProfileUtils, "backend_profile_data_to_profile", function (func, backend_profile_data)
  local character = backend_profile_data and backend_profile_data.character
  local owner = Storage.official_read_owners[character]
  local native_update = (owner or Storage.pending_official_open)
    and called_from_realms("Realms/scripts/mods/Realms/protocol/profile_update")
  if owner and native_update then
    Storage.official_read_owners[character] = nil
    if not Storage.official_read_current(owner) then error("Official inventory request superseded") end
  end
  local official_profile = func(backend_profile_data)
  if native_update then Storage.observe_official_profile(official_profile) end
  return official_profile
end)

local Workspace = mod:io_dofile("realms_loadout/scripts/mods/realms_loadout/workspace_router")
Workspace.install()

local OFFICIAL_UI = "realms_loadout/scripts/mods/realms_loadout/official_ui"

local function realms_session()
  local realms_mod = get_mod("Realms")

  return realms_mod and realms_mod._session or nil
end

local function is_realms_client()
  local session = realms_session()

  return session and type(session.is_active_client) == "function" and session:is_active_client() or false
end

local function is_realms_host()
  local session = realms_session()

  return session and type(session.is_active_host) == "function" and session:is_active_host() or false
end

mod.on_setting_changed = function (setting_id)
  if setting_id == "allow_all_archetype_weapons" then
    WeaponCatalog.reset_cache()
  elseif setting_id == "use_local_cosmetic_catalog" or setting_id == "allow_all_archetype_cosmetics" then
    local ui = Managers and Managers.ui
    if not ui then return end
    local cosmetics = ui:view_instance("realms_inventory_cosmetics_view")
    if cosmetics then cosmetics:event_force_refresh_inventory() end
    if setting_id == "use_local_cosmetic_catalog" then
      local weapon_cosmetics = ui:view_instance("realms_inventory_weapon_cosmetics_view")
      if weapon_cosmetics then weapon_cosmetics:event_force_refresh_inventory() end
    end
  end
end

mod.on_setting_changed()

-- Register every copied official UI module as a local io-require path.
local require_paths = {
  "realms_loadout/scripts/mods/realms_loadout/storage",
  "realms_loadout/scripts/mods/realms_loadout/cosmetic_catalog",
  "realms_loadout/scripts/mods/realms_loadout/weapon_cosmetic_catalog",
  "realms_loadout/scripts/mods/realms_loadout/weapon_catalog",
  "realms_loadout/scripts/mods/realms_loadout/attachment_catalog",
  OFFICIAL_UI .. "/inventory_background_view/inventory_background_view",
  OFFICIAL_UI .. "/inventory_view/inventory_view",
  OFFICIAL_UI .. "/private_item_grid",
  OFFICIAL_UI .. "/private_grid_init",
  OFFICIAL_UI .. "/cosmetics_inspect_view",
  OFFICIAL_UI .. "/inventory_cosmetics_view/inventory_cosmetics_view",
  OFFICIAL_UI .. "/inventory_weapon_cosmetics_view/inventory_weapon_cosmetics_view",
  OFFICIAL_UI .. "/inventory_weapons_view/inventory_weapons_view",
  OFFICIAL_UI .. "/inventory_weapons_view/inventory_weapon_stats_view_element",
  OFFICIAL_UI .. "/inventory_weapons_view/inventory_item_stats_blueprints",
  OFFICIAL_UI .. "/inventory_weapon_details_view/inventory_weapon_details_view",
  OFFICIAL_UI .. "/inventory_weapon_marks_view/inventory_weapon_marks_view",
  OFFICIAL_UI .. "/weapon_forge_view/weapon_forge_view",
  OFFICIAL_UI .. "/weapon_shrine_view/weapon_shrine_view",
  OFFICIAL_UI .. "/weapon_forge_view/forge_view_element_weapon_stats",
  OFFICIAL_UI .. "/weapon_forge_view/forge_view_element_weapon_stats_definitions",
  OFFICIAL_UI .. "/weapon_forge_view/forge_item_stats_blueprints",
  OFFICIAL_UI .. "/weapon_forge_view/forge_view_element_perks_item",
  OFFICIAL_UI .. "/weapon_forge_view/forge_view_element_perks_item_blueprints",
  OFFICIAL_UI .. "/weapon_forge_view/forge_view_element_perks_item_definitions",
  OFFICIAL_UI .. "/weapon_forge_view/forge_view_element_trait_inventory",
  OFFICIAL_UI .. "/weapon_forge_view/forge_view_element_trait_inventory_blueprints",
  OFFICIAL_UI .. "/weapon_forge_view/forge_view_element_trait_inventory_definitions",
  OFFICIAL_UI .. "/view_element_profile_presets/view_element_profile_presets",
}

for i = 1, #require_paths do
  mod:add_require_path(require_paths[i])
end


local function view_data(view_name, class_name, path, package_name, extra)
  local data = {
    view_name = view_name,
    view_settings = {
      class = class_name,
      init_view_function = function ()
        return true
      end,
      path = path,
      package = package_name,
      state_bound = true,
      disable_game_world = true,
      enter_sound_events = {
        UISoundEvents.default_menu_enter
      },
      exit_sound_events = {
        UISoundEvents.default_menu_exit
      },
      wwise_states = {
        options = WwiseGameSyncSettings.state_groups.options.ingame_menu
      }
    },
    view_transitions = {}
  }

  for key, value in pairs(extra or {}) do
    data.view_settings[key] = value
  end

  return data
end

mod:register_view(view_data(
  "realms_inventory_background_view",
  "RealmsInventoryBackgroundView",
  OFFICIAL_UI .. "/inventory_background_view/inventory_background_view",
  "packages/ui/views/inventory_background_view/inventory_background_view",
  {
    display_name = "loc_inventory_background_view_display_name",
    preload_in_hub = "always",
    use_transition_ui = true,
    levels = {
      "content/levels/ui/inventory/inventory",
      "content/levels/ui/credits_vendor/credits_vendor",
      "content/levels/ui/crafting_view_itemization/crafting_view_itemization"
    }
  }
))

mod:register_view(view_data(
  "realms_inventory_view",
  "RealmsInventoryView",
  OFFICIAL_UI .. "/inventory_view/inventory_view",
  "packages/ui/views/inventory_view/inventory_view",
  {
    display_name = "loc_inventory_view_display_name",
    parent_transition_view = "realms_inventory_background_view",
    preload_in_hub = "not_ps5"
  }
))

mod:register_view(view_data(
  "realms_cosmetics_inspect_view",
  "RealmsCosmeticsInspectView",
  OFFICIAL_UI .. "/cosmetics_inspect_view",
  "packages/ui/views/cosmetics_inspect_view/cosmetics_inspect_view",
  {
    preload_in_hub = "not_ps5",
    use_transition_ui = true,
    levels = { "content/levels/ui/cosmetics_preview/cosmetics_preview" }
  }
))

mod:register_view(view_data(
  "realms_inventory_cosmetics_view",
  "RealmsInventoryCosmeticsView",
  OFFICIAL_UI .. "/inventory_cosmetics_view/inventory_cosmetics_view",
  "packages/ui/views/inventory_cosmetics_view/inventory_cosmetics_view",
  {
    display_name = "loc_inventory_cosmetics_view_display_name",
    preload_in_hub = "always",
    use_transition_ui = true,
    levels = { "content/levels/ui/cosmetics_preview/cosmetics_preview" }
  }
))

mod:register_view(view_data(
  "realms_inventory_weapon_cosmetics_view",
  "RealmsInventoryWeaponCosmeticsView",
  OFFICIAL_UI .. "/inventory_weapon_cosmetics_view/inventory_weapon_cosmetics_view",
  "packages/ui/views/inventory_weapon_cosmetics_view/inventory_weapon_cosmetics_view",
  {
    display_name = "loc_inventory_weapon_cosmetics_view_display_name",
    preload_in_hub = "not_ps5_nor_lockhart",
    use_transition_ui = true
  }
))

mod:register_view(view_data(
  "realms_inventory_weapons_view",
  "RealmsInventoryWeaponsView",
  OFFICIAL_UI .. "/inventory_weapons_view/inventory_weapons_view",
  "packages/ui/views/inventory_weapons_view/inventory_weapons_view",
  {
    display_name = "loc_inventory_weapons_view_display_name",
    preload_in_hub = "not_ps5",
    use_transition_ui = true,
    levels = {
      "content/levels/ui/inventory_weapon_view/inventory_weapon_view"
    }
  }
))

mod:register_view(view_data(
  "realms_inventory_weapon_details_view",
  "RealmsInventoryWeaponDetailsView",
  OFFICIAL_UI .. "/inventory_weapon_details_view/inventory_weapon_details_view",
  "packages/ui/views/inventory_weapon_details_view/inventory_weapon_details_view",
  {
    display_name = "loc_inventory_weapon_details_view_display_name",
    preload_in_hub = "not_ps5_nor_lockhart",
    use_transition_ui = false
  }
))

mod:register_view(view_data(
  "realms_inventory_weapon_marks_view",
  "RealmsInventoryWeaponMarksView",
  OFFICIAL_UI .. "/inventory_weapon_marks_view/inventory_weapon_marks_view",
  "packages/ui/views/inventory_weapon_marks_view/inventory_weapon_marks_view",
  {
    display_name = "loc_inventory_weapon_marks_view_display_name",
    preload_in_hub = "not_ps5",
    use_transition_ui = true
  }
))

mod:register_view(view_data(
  "realms_weapon_forge_view",
  "RealmsWeaponForgeView",
  OFFICIAL_UI .. "/weapon_forge_view/weapon_forge_view",
  "packages/ui/views/credits_goods_vendor_view/credits_goods_vendor_view",
  {
    display_name = "weapon_forge_view_display_name",

    preload_in_hub = "not_ps5",
    use_transition_ui = true
  }
))

mod:register_view(view_data(
  "realms_weapon_shrine_view",
  "RealmsWeaponShrineView",
  OFFICIAL_UI .. "/weapon_shrine_view/weapon_shrine_view",
  "packages/ui/views/credits_goods_vendor_view/credits_goods_vendor_view",
  {
    display_name = "shrine_title",
    preload_in_hub = "not_ps5",
    use_transition_ui = true
  }
))

local VIEW_NAME = "realms_inventory_background_view"

mod.workspace_page = { view_name = VIEW_NAME,
  -- Optional equipment-preset protocol. Providers retain ownership of their
  -- own data and selection UI; extensions only attach data to a stable slot.
  presets = { namespace = "local_equipment", list = Storage.get_profile_presets,
    active = Storage.get_active_profile_preset_id },
  available = Storage.realms_workspace_available,
  prepare = function(parent) if not parent._rl_entry_loadout then Storage.refresh_loadouts_cache() end end,
  can_select = function(view, tab) return view:can_select_workspace_page(tab) end,
  select = function(view, tab) return view:select_workspace_page(tab) end }
mod.workspace_pages = {
  { id = "equipment", order = 10, label = function() return mod:localize("workspace_equipment") end, page = mod.workspace_page },
  { id = "cosmetics", order = 20, label = function() return mod:localize("workspace_cosmetics") end, page = mod.workspace_page },
  { id = "forge", order = 30, label = function() return mod:localize("workspace_forge") end, page = mod.workspace_page },
  { id = "shrine", order = 35, label = function() return mod:localize("workspace_shrine") end, page = mod.workspace_page },
}
mod.open_view = function() return Workspace.open("equipment") end
mod:command("realms_loadout", mod:localize("command_open_view"), mod.open_view)

-- The local view is opt-in: it opens with the player's own keybind
-- (open_view_bind) or the explicit chat commands below. It no longer replaces
-- Realms' inventory button or input legend, and it does not touch other keys.

-- Delay only the local, editable inventory until Realms has applied the official loadout.
mod:hook("UIManager", "open_view", function(func, self, name, transition_time, close_previous,
    close_all, close_transition_time, context, settings_override)
  if name == "inventory_background_view" and not (context and context.is_readonly) then
    local player = Managers.player and Managers.player:local_player_safe(1)
    if player and not player.__deleted and (not context or not context.player or context.player == player) then
      local mission_keybind
      local function open_native()
        if Managers.ui ~= self or (context and context.parent and context.parent.__deleted) then return false end
        if mission_keybind then return mission_keybind() end
        return func(self, name, transition_time, close_previous, close_all, close_transition_time, context, settings_override)
      end
      local handled = Storage.request_official_ui_open(player, open_native)
      if handled ~= nil then
        -- Re-enter the mission shortcut so Realms tracks and closes the view under its own room rules.
        if handled and called_from_realms("Realms/scripts/mods/Realms/core/loadout_changes") then
          mission_keybind = get_mod("SoloPlay").keybind_open_inventory
        end
        return handled
      end
    end
  end
  return func(self, name, transition_time, close_previous, close_all, close_transition_time, context, settings_override)
end)

mod:hook("RealmsPreparationView", "on_enter", function (func, self, ...)
  func(self, ...)

  if Storage.realms_workspace_selected() then
    Storage.apply_active_on_host({ source = "preparation_enter" })
  end
end)

local registered_event_manager
local previous_permission

local function room_permission_changed()
  if not mod:is_enabled() then return end
  local allowed = Storage.realms_profile_changes_allowed()
  if allowed == previous_permission then return end
  previous_permission = allowed
  if mod.loadout_transaction_permission_changed then mod.loadout_transaction_permission_changed(allowed) end
  local request = Storage.pending_official_open
  if request and request.in_room and not allowed then Storage.pending_official_open = nil end
end

mod.loadout_context_changed = function()
  if not mod:is_enabled() then return end
  local connection = Managers.connection and (Managers.connection._connection_host or Managers.connection._connection_client)
  local active = is_realms_client() or is_realms_host()
  if (mod._loadout_connection and connection ~= mod._loadout_connection)
    or (mod._realms_session_active and not active) then
    Storage.clear_realms_profile_state(true)
  end
  mod._loadout_connection, mod._realms_session_active = connection, active
  room_permission_changed()
  if mod.custom_talents_context_changed then mod.custom_talents_context_changed() end
  if mod.loadout_transaction_context_changed then mod.loadout_transaction_context_changed() end
  Workspace.context_changed()
  Storage.official_handoff_changed()
end

mod.event_loadout_player_set_profile = function(_, player, profile)
  if not mod:is_enabled() or not player or player.__deleted then return end
  if mod.custom_talents_profile_changed then mod.custom_talents_profile_changed(player, profile) end
  if mod.loadout_transaction_profile_changed then
    mod.loadout_transaction_profile_changed(player:peer_id(), player:local_player_id())
  end
  if player == Managers.player:local_player_safe(1) then
    Workspace.context_changed()
    Storage.official_handoff_changed()
  end
end

mod.event_loadout_profile_updated = function(_, peer, id, profile)
  if not mod:is_enabled() then return end
  local hooks = mod._realms_profile_hooks
  if hooks then hooks.profile_updated(peer, id, profile) end
  if mod.loadout_transaction_profile_updated then mod.loadout_transaction_profile_updated(peer, id, profile) end
  local player = Managers.player and Managers.player:player(peer, id)
  if player and player == Managers.player:local_player_safe(1) then Storage.official_handoff_changed() end
end

mod.event_loadout_player_removed = function(_, player)
  if not mod:is_enabled() then return end
  local hooks = mod._realms_profile_hooks
  if hooks then hooks.player_removed(player) end
  Workspace.context_changed()
  Storage.official_handoff_changed()
end

local function unregister_loadout_events()
  if registered_event_manager then
    registered_event_manager:unregister(mod, "event_player_set_profile")
    registered_event_manager:unregister(mod, "event_player_profile_updated")
    registered_event_manager:unregister(mod, "player_removed")
    registered_event_manager = nil
  end
end

local function register_loadout_events()
  local events = Managers.event
  if not events or registered_event_manager == events then return end
  unregister_loadout_events()
  events:register(mod, "event_player_set_profile", "event_loadout_player_set_profile",
    "event_player_profile_updated", "event_loadout_profile_updated", "player_removed", "event_loadout_player_removed")
  registered_event_manager = events
end

mod:hook_safe("ConnectionManager", "set_connection_host", mod.loadout_context_changed)
mod:hook_safe("ConnectionManager", "set_connection_client", mod.loadout_context_changed)
mod:hook_safe("ConnectionManager", "shutdown_connections", mod.loadout_context_changed)
mod:hook_safe("PlayerManager", "add_player", function(self, _, _, peer, id, profile)
  mod.loadout_context_changed()
  mod.event_loadout_player_set_profile(mod, self:player(peer, id), profile)
end)

function mod.on_game_state_changed()
  if not mod:is_enabled() then return end
  register_loadout_events()
  mod.loadout_context_changed()
end

function mod.on_all_mods_loaded()
  register_loadout_events()
  mod.loadout_context_changed()
  local realms = get_mod("Realms")
  if realms and realms.on_setting_changed then
    mod:hook_safe(realms, "on_setting_changed", room_permission_changed)
  end
  if realms and realms._session and realms._session.apply_remote_server_settings then
    -- Realms applies the finalizing bit after the server settings in the same snapshot.
    local Promise = require("scripts/foundation/utilities/promise")
    mod:hook_safe(realms._session, "apply_remote_server_settings", function()
      room_permission_changed()
      Promise.resolved():next(room_permission_changed)
    end)
  end
  if realms and realms._session_control and realms._session_control.send_to_clients then
    mod:hook_safe(realms._session_control, "send_to_clients", function(protocol, message)
      if protocol == "realms-preparation" and message == "snapshot" then room_permission_changed() end
    end)
  end
  -- UI assets are declared in .mod. DMF owns one reference per package and
  -- releases it after custom views are destroyed on reload or game shutdown.

  local better = get_mod("BetterLoadouts")
  local loadout_names = get_mod("LoadoutNames")

  if (better and better.BL) or loadout_names then
    -- Discover optional integrations after mod initialization. Warm requires
    -- reuse the private class and do not register its hooks again.
    require("realms_loadout/scripts/mods/realms_loadout/official_ui/view_element_profile_presets/view_element_profile_presets")
    if mod._ensure_background_compat then mod._ensure_background_compat() end
  end
end







function mod.on_disabled(initial_or_exit)
  unregister_loadout_events()
  Storage.cancel_character_initialization()
  Workspace.cleanup()
  local ui = Managers.ui
  if ui and ui:view_instance(VIEW_NAME) then ui:close_view(VIEW_NAME, true) end
  Storage.clear_realms_profile_state(not initial_or_exit)
end

function mod.on_enabled()
  register_loadout_events()
  mod.loadout_context_changed()
end
mod.on_unload = mod.on_disabled

-- Talent functionality is owned by this mod. Compose callbacks so equipment
-- cleanup, talent restoration and Realms transport share the same lifetime.
local Talents = mod:io_dofile("realms_loadout/scripts/mods/realms_loadout/talents/component")
for _, name in ipairs({ "on_all_mods_loaded", "on_setting_changed", "on_game_state_changed", "on_disabled", "on_unload", "on_enabled" }) do
  local equipment_callback, talent_callback = mod[name], Talents[name]
  mod[name] = function(...)
    if name == "on_disabled" or name == "on_unload" then
      if talent_callback then talent_callback(...) end
      if equipment_callback then equipment_callback(...) end
      return
    end
    if equipment_callback then equipment_callback(...) end
    if talent_callback then talent_callback(...) end
  end
end
