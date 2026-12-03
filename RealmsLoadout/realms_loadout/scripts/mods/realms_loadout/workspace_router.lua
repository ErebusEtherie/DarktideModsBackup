local mod = get_mod("realms_loadout")
if mod._workspace_router then return mod._workspace_router end
local Router = {}
mod._workspace_router = Router
local Storage = mod:io_dofile("realms_loadout/scripts/mods/realms_loadout/storage")

function Router.entries(player)
  local result = {}
  for _, entry in ipairs(mod.workspace_pages or {}) do result[#result + 1] = entry end
  for _, entry in ipairs(mod.talent_workspace_entries and mod.talent_workspace_entries() or {}) do
    if not entry.applies or entry.applies(player) then result[#result + 1] = entry end
  end
  table.sort(result, function(a, b)
    if a.order == b.order then return a.id < b.id end
    return a.order < b.order
  end)
  return result
end

function Router.page(tab, player)
  for _, entry in ipairs(Router.entries(player)) do if entry.id == tab then return entry.page end end
end

function Router.equipment_page() return mod.workspace_page end

function Router.context_changed()
  local handler = Managers.ui and Managers.ui._view_handler
  local shell = handler and handler._transition_ui and handler:view_instance(mod._workspace_window_name)
  if shell and shell:entered() then shell:workspace_context_changed() end
end

function Router.open(tab)
  if not mod:is_enabled() or not Managers.ui then return false end
  local player = Managers.player and Managers.player:local_player_safe(1)
  local profile = player and not player.__deleted and player:profile()
  if not profile or not profile.archetype then return false end
  local page = Router.page(tab, player)
  if not page or (page.available and not page.available(player)) then return false end
  local view = Managers.ui:view_instance(mod._workspace_window_name)
  if view then return view:select_page(tab) end
  if Managers.ui:view_active(mod._workspace_window_name) then
    mod._workspace_requested_tab = tab
    return true
  end
  if Managers.ui:view_active("inventory_background_view") then
    mod:notify(mod:localize("workspace_close_native")); return false
  end
  local realms = get_mod("Realms")
  local preparation = realms and realms._preparation
  if preparation and preparation.is_finalizing and preparation.is_finalizing() then return false end
  if preparation and preparation.is_waiting and preparation.is_waiting()
    and preparation.local_ready and preparation.local_ready() then preparation.perform_action() end

  Managers.ui:open_view(mod._workspace_window_name, nil, nil, nil, nil,
    { player = player, initial_page = tab, is_readonly = false })
  return true
end

function Router.install()
  if mod._workspace_window_name then return end
  mod._workspace_window_name = "realms_loadout_workspace_view"
  local path = "realms_loadout/scripts/mods/realms_loadout/workspace_shell"
  mod:add_require_path(path)
  mod:register_view({ view_name = mod._workspace_window_name, view_settings = {
    class = "realms_loadoutWorkspaceShell", path = path, state_bound = true,
    package = "packages/ui/views/inventory_background_view/inventory_background_view",
    init_view_function = function() return true end,
  }, view_transitions = {} })
  mod:command("rl", mod:localize("workspace_command"), function() return Router.open("equipment") end)
  mod:hook_safe("UIViewHandler", "_force_close", function(handler, name)
    if mod._realms_inspect_view_closed then mod._realms_inspect_view_closed(name, not handler._transition_ui) end
    if not handler._transition_ui then return end -- The handler is being destroyed.
    local inventory = handler:view_instance(mod.workspace_page.view_name)
    local pending = inventory and inventory._pending_workspace_view
    if inventory and (inventory._active_view == name or (pending and pending.closing == name)) then
      inventory:workspace_view_closed(name)
    end
    local shell = handler:view_instance(mod._workspace_window_name)
    if shell and (shell._closing_views or shell._child == name) then shell:workspace_view_closed(name) end
  end)
end

function Router.cleanup()
  mod._workspace_requested_tab = nil
  if Managers.ui and mod._workspace_window_name and Managers.ui:view_active(mod._workspace_window_name) then
    Managers.ui:close_view(mod._workspace_window_name, true)
  end
end

return Router
