local mod = get_mod("realms_loadout")
if mod._inventory_talent_extension then return mod._inventory_talent_extension end
local Router = mod:io_dofile("realms_loadout/scripts/mods/realms_loadout/workspace_router")
local Extension = {}
mod._inventory_talent_extension = Extension
local TREE = "realms_loadout_talent_view"
local STIMM = "realms_loadout_stimm_view"
local pages = setmetatable({}, { __mode = "k" })

local function enabled(view)
  local root = view._context and view._context.parent
  return mod:is_enabled() and not view.__deleted and root and not root.__deleted and not root._workspace_invalid
    and mod.talent_workspace_page.available(view._preview_player)
end

local function is_tree(name)
  return name == TREE or name == STIMM
end

local function refresh_tree(view, resolved)
  local tree = Managers.ui:view_instance(view._active_view)
  if tree and tree.closing_view then return end
  mod.workspace_prepare(view, resolved, view._active_view)
  if tree and not tree.__deleted and tree._context.parent == view and tree.replace_selected_nodes then
    tree:replace_selected_nodes(view._current_profile_equipped_talents)
  end
end

local function editable_tree(view)
  if not is_tree(view._active_view) or not enabled(view) or view._is_readonly
    or view._context.parent._workspace_closing then return end
  local tree = Managers.ui:view_instance(view._active_view)
  if tree and not tree.__deleted and not tree.closing_view and tree._context.parent == view
    and not tree._is_readonly and not tree._input_blocked and tree:can_exit() then return tree end
end

function Extension.attach(view, context)
  -- Scope the override to the existing inventory instance inside the custom
  -- workspace. The I-key inventory and all other BaseView users are untouched.
  if view._tpm_inventory_attached or not context or not context.realms_workspace or not context.parent
    or context.parent.view_name ~= mod._workspace_window_name or view.view_name ~= mod.workspace_page.view_name then return end
  view._tpm_inventory_attached = true
  local root = context.parent
  local entry_loadout = (context.workspace_tab == "talents" or context.workspace_tab == "stimms") and context.resolved
  view._workspace_session_owned, view._character, view._connection = true, root._character, root._connection

  local function wrap(name, callback)
    local original = view[name]
    if type(original) == "function" then view[name] = function(self, ...) return callback(original, self, ...) end end
  end
  local function requested_tab(self)
    local owner = self._context.parent
    return owner._requested_page or owner._selected_page or self._context.workspace_tab
  end

  wrap("_setup_input_legend", function(original, self, ...)
    local result = original(self, ...)
    local legend = self._input_legend_element
    if legend and legend ~= self._tpm_reset_legend then
      self._tpm_reset_legend = legend
      -- Extend the existing native legend: its input action supplies both the
      -- remappable reset key and the clickable, right-aligned button.
      legend:add_entry("loc_talent_menu_action_clear_all_points", "hotkey_menu_special_1",
        function() return editable_tree(self) ~= nil end,
        function()
          local tree = editable_tree(self)
          if tree then tree:cb_on_clear_all_talents_pressed() end
        end, "right_alignment")
    end
    return result
  end)

  wrap("_switch_active_view", function(original, self, name, ...)
    if not enabled(self) and (is_tree(name) or name == "talent_builder_view") then return end
    -- Finish inventory/preset setup before opening the requested talent child.
    -- Opening equipment first makes can_exit false while its resources load.
    if self._tpm_initial_talent_setup then return end
    if name == "talent_builder_view" then name = TREE end
    if is_tree(name) and self._active_view == name and not self._pending_workspace_view
      and not Managers.ui:is_view_closing(name) then return end
    return original(self, name, ...)
  end)
  wrap("_open_active_view", function(original, self, name, options)
    if is_tree(name) then
      mod.workspace_prepare(self, options and options.resolved, name)
    end
    return original(self, name, options)
  end)

  wrap("can_select_workspace_page", function(original, self, tab)
    if (tab == "talents" or tab == "stimms") and enabled(self) then return self:is_inventory_synced() and self:can_exit() end
    return original(self, tab)
  end)
  wrap("select_workspace_page", function(original, self, tab)
    if (tab ~= "talents" and tab ~= "stimms") or not enabled(self) then return original(self, tab) end
    if not self:can_select_workspace_page(tab) then return false end
    -- The existing inventory retains its equipment/cosmetics/forge state and
    -- preset controls. Only its talent child is replaced.
    self._top_panel:set_selected_panel_index(nil)
    self:_switch_active_view(tab == "stimms" and STIMM or TREE, { player_mode = true, can_exit = true,
      resolved = tab == context.workspace_tab and entry_loadout or nil })
    entry_loadout = nil
    return true
  end)
  wrap("_can_swap_weapon", function(original, self, ...)
    if enabled(self) and is_tree(self._active_view) then return false end
    return original(self, ...)
  end)
  wrap("_setup_inventory", function(original, self, ...)
    local tab = requested_tab(self)
    self._tpm_initial_talent_setup = not self._active_view and enabled(self) and (tab == "talents" or tab == "stimms")
    local result = original(self, ...)
    self._tpm_initial_talent_setup = nil
    if enabled(self) and (tab == "talents" or tab == "stimms") then
      root._requested_page = tab
      root:workspace_page_ready()
    end
    return result
  end)

  wrap("event_on_profile_preset_changed", function(original, self, ...)
    if not enabled(self) then return original(self, ...) end
    local editing = is_tree(self._active_view)
    if editing then mod.workspace_commit(self, { apply = false }) end
    local resolved = original(self, ...)
    if entry_loadout and resolved then entry_loadout = resolved end
    if resolved and editing then
      refresh_tree(self, resolved)
    end
    return resolved
  end)
  wrap("event_on_player_preset_created", function(original, self, ...)
    if not enabled(self) or not is_tree(self._active_view) then return original(self, ...) end
    mod.workspace_commit(self, { apply = false })
    return original(self, ...)
  end)
  wrap("_save_current_talents_to_profile_preset", function(original, self, ...)
    if not enabled(self) then return original(self, ...) end
    -- Original equipment saves must never receive the extended talent nodes.
  end)
  wrap("_apply_current_talents_to_profile", function(original, self, ...)
    if enabled(self) then return mod.workspace_commit(self) end
    return original(self, ...)
  end)
  wrap("on_exit", function(original, self, ...)
    if enabled(self) then mod.workspace_commit(self) end
    return original(self, ...)
  end)


end

function Extension.entries()
  local page = Router.equipment_page()
  if not page then return {} end
  if not pages[page] then
    pages[page] = { { id = "talents", order = 40, page = page,
      label = function() return mod:localize("workspace_talents") end, applies = mod.talent_workspace_page.available },
      { id = "stimms", order = 45, page = page, label = function() return Localize("loc_broker_stimm_builder_view_display_name") end,
        applies = function(player)
          local profile = player and player:profile()
          return mod.talent_workspace_page.available(player) and profile and profile.archetype
            and profile.archetype.specialization_talent_layout_file_path ~= nil
        end } }
  end
  return pages[page]
end

mod.talent_workspace_entries = Extension.entries

return Extension
