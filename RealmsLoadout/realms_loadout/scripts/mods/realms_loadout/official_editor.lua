-- Official inventory editing without replacing the active Realms profile.
-- Only explicitly tagged view contexts (and their children) use this facade.
local owner_mod = get_mod("realms_loadout")
if owner_mod._module_OfficialEditor then return owner_mod._module_OfficialEditor end

local OfficialEditor = {}
local editors = setmetatable({}, { __mode = "k" })
local players = setmetatable({}, { __mode = "kv" })
local views = setmetatable({}, { __mode = "k" })
local installed = setmetatable({}, { __mode = "k" })
local equipment_editor
local write_tracker
local same_character
local unpack_values = unpack or table.unpack

local function pack_values(...)
  return { n = select("#", ...), ... }
end

local function connection_identity()
  local manager = Managers.connection
  return manager, manager and (manager._connection_host or manager._connection_client)
end

function OfficialEditor.create(player, profile, generation)
  local live = player and player:profile()
  local archetype = profile and profile.archetype
  local live_archetype = live and live.archetype

  if not player or not profile or not generation or profile.character_id ~= player:character_id() then
    return nil, "official_editor_character_mismatch"
  end

  -- UI identity helpers may still read the real player's archetype metadata.
  if not archetype or not live_archetype or archetype.name ~= live_archetype.name
    or archetype.breed ~= live_archetype.breed then
    return nil, "official_editor_archetype_mismatch"
  end

  local snapshot = table.clone_instance(profile)
  local editor = { real_player = player, profile = snapshot, generation = generation }
  editor.connection_manager, editor.connection = connection_identity()
  local facade = {
    _profile = snapshot,
    profile = function () return snapshot end,
    character_id = function () return snapshot.character_id end,
  }

  setmetatable(facade, {
    __index = function (_, key)
      local value = player[key]

      if type(value) == "function" then
        return function (_, ...) return value(player, ...) end
      end

      return value
    end,
  })

  editor.player = facade
  editors[editor], players[facade] = true, editor

  return editor
end

function OfficialEditor.editor_for(value)
  return value and (players[value] or views[value]) or nil
end

function OfficialEditor.real_player(player)
  local editor = players[player]

  return editor and editor.real_player or player
end

function OfficialEditor.set_write_tracker(callback)
  write_tracker = callback
end

function OfficialEditor.context(editor, existing)
  if not editors[editor] or (existing and existing.debug) then
    return nil, "invalid_official_editor_context"
  end

  local context = {}

  for key, value in pairs(existing or {}) do context[key] = value end

  context.player = editor.player
  context._rl_official_editor = editor

  return context
end

function OfficialEditor.owns(view, editor)
  return editor ~= nil and views[view] == editor and view._preview_player == editor.player
end

local function context_editor(context)
  if not context then return nil end

  local explicit = context._rl_official_editor
  local editor = (editors[explicit] and explicit) or players[context.player] or views[context.parent]

  if editor and (not context.player or context.player == editor.player or context.player == editor.real_player) then
    return editor
  end
end

local function fix_owner(view)
  if views[view] and view._is_own_player ~= nil then
    view._is_own_player = true
  end
end

local function bind_view(func, self, settings, context, ...)
  local editor = context_editor(context)

  if editor then
    context = assert(OfficialEditor.context(editor, context))
    views[self] = editor
    self._player = function () return editor.player end
  end

  local result = func(self, settings, context, ...)

  fix_owner(self)

  return result
end

-- This is deliberately synchronous: the native equipment method calls Items
-- immediately, while backend promises may settle after this editor has closed.
function OfficialEditor.call_equipment_save(editor, func, self, ...)
  if not OfficialEditor.owns(self, editor) then return func(self, ...) end
  if not same_character(editor) then
    return require("scripts/foundation/utilities/promise").rejected("official_editor_identity_changed")
  end

  local previous = equipment_editor
  equipment_editor = editor
  local result = pack_values(pcall(func, self, ...))
  equipment_editor = previous

  if not result[1] then error(result[2], 0) end

  return unpack_values(result, 2, result.n)
end

same_character = function (editor)
  local manager, connection = connection_identity()
  local player_manager = Managers.player
  local player = player_manager and player_manager:local_player(1)

  return owner_mod._realms_official_editor == editor
    and owner_mod._realms_official_ui_generation == editor.generation
    and player == editor.real_player and not player.__deleted
    and player:character_id() == editor.profile.character_id
    and manager == editor.connection_manager and connection == editor.connection
end

function OfficialEditor.install(mod)
  if installed[mod] then return end
  installed[mod] = true

  local view_classes = {
    "InventoryBackgroundView", "InventoryView", "InventoryWeaponsView", "InventoryCosmeticsView",
    "InventoryWeaponCosmeticsView", "TalentBuilderView", "BrokerStimmBuilderView",
    "MasteriesOverviewView", "MasteryView", "InventoryWeaponMarksView",
    "InventoryWeaponDetailsView", "StoreItemDetailView",
  }

  for _, class_name in ipairs(view_classes) do mod:hook(class_name, "init", bind_view) end

  -- BaseView can finish loading synchronously inside init. Correct the three
  -- native direct-local-player comparisons before widgets/on_enter run.
  mod:hook("BaseView", "_on_view_requirements_complete", function (func, self, ...)
    fix_owner(self)
    return func(self, ...)
  end)

  local Items = require("scripts/utilities/items")
  local Promise = require("scripts/foundation/utilities/promise")
  local TalentLayoutParser = require("scripts/ui/views/talent_builder_view/utilities/talent_layout_parser")
  local MasteryService = require("scripts/managers/data_service/services/mastery_service")
  local MasterItems = require("scripts/backend/master_items")

  local function equipment_save(editor, kind, items)
    if not same_character(editor) then return Promise.rejected("official_editor_identity_changed") end

    local service = Managers.data_service.profiles
    local character_id = editor.profile.character_id
    local promise

    if kind == "unequip_slots" then
      promise = service:unequip_slots(character_id, items)
    elseif items then
      local ids, names = {}, {}
      local breed = editor.profile.archetype.breed

      for slot, item in pairs(items) do
        if item and (not item.breeds or table.contains(item.breeds, breed))
          and (not item.slots or table.contains(item.slots, slot)) then
          if kind == "equip_slot_master_items" then
            ids[slot] = item.name
          elseif item.gear_id then
            ids[slot] = item.gear_id
          elseif item.name then
            names[slot] = item.name
          end
        end
      end

      if kind == "equip_slot_master_items" then
        promise = service:equip_master_items_in_slots(character_id, ids)
      else
        promise = service:equip_items_in_slots(character_id, ids, names)
      end
    end

    if not promise then return end

    -- Match Items' true/false result, without its live-profile notification or
    -- client-loadout waiting flag. Backend persistence is the only effect.
    return promise:next(function () return true end):catch(function (reason)
      Log.error("Items", "Official editor equipment save failed: %s", tostring(reason))
      return false
    end)
  end

  for _, name in ipairs({ "equip_slot_items", "equip_slot_master_items", "unequip_slots" }) do
    local kind = name
    mod:hook(Items, kind, function (func, ...)
      if equipment_editor then return equipment_save(equipment_editor, kind, ...) end
      return func(...)
    end)
  end

  function OfficialEditor.save_talents(func, self, player, talent_info, specialization_info)
    local editor = players[player]
    if not editor then return func(self, player, talent_info, specialization_info) end
    if not same_character(editor) then return Promise.rejected("official_editor_identity_changed") end

    if talent_info then
      talent_info.packed_talents = TalentLayoutParser.pack_backend_data(talent_info.layout, talent_info.node_tiers)
    end

    if specialization_info then
      specialization_info.packed_talents = TalentLayoutParser.pack_backend_data(specialization_info.layout, specialization_info.node_tiers)
    end

    local promise = self._backend_interface.characters:set_talents_v2(editor.profile.character_id, talent_info, specialization_info)
    promise:catch(function (reason)
      Log.error("Talents", "Official editor talent save failed: %s", tostring(reason))
    end)

    return promise
  end

  function OfficialEditor.save_cosmetics(func, self, ...)
    local editor = views[self]
    if not editor then return func(self, ...) end

    local promise
    if not same_character(editor) then
      promise = Promise.rejected("official_editor_identity_changed")
    else
      local selected_item = self._selected_item
      local gear_id = selected_item and selected_item.gear_id
      local gear
      local skin_promise = Promise.resolved()

      if self._equipped_weapon_skin_name ~= self._starting_weapon_skin_name then
        skin_promise = Items.equip_weapon_skin(selected_item, self._equipped_weapon_skin)
      end

      promise = skin_promise:next(function (result)
        gear = result and result.item or gear

        if self._equipped_weapon_trinket_name ~= self._starting_weapon_trinket_name then
          if not same_character(editor) then return Promise.rejected("official_editor_identity_changed") end
          local item = gear and MasterItems.get_item_instance(gear, gear_id) or selected_item
          return Items.equip_weapon_trinket(item, self._equipped_weapon_trinket)
        end
      end):next(function (result)
        gear = result and result.item or gear

        if gear and same_character(editor) then
          local item = MasterItems.get_item_instance(gear, gear_id)
          if item then
            Managers.ui:item_icon_updated(item)
            Managers.event:trigger("event_weapon_cosmetic_updated", item)
          end
        end

        return true
      end)
    end

    promise:catch(function (reason)
      Log.error("Items", "Official editor weapon cosmetics save failed: %s", tostring(reason))
    end)

    if write_tracker then write_tracker(editor.player, "cosmetics", promise) end

    return promise
  end

  -- Mark changes enter the service synchronously, unlike discard's deferred
  -- delete step. Observe the original service promise without copying its UI.
  mod:hook("InventoryBackgroundView", "event_switch_mark", function (func, self, ...)
    return OfficialEditor.call_equipment_save(views[self], func, self, ...)
  end)
  mod:hook(MasteryService, "switch_mark", function (func, self, ...)
    local editor = equipment_editor
    if not editor then return func(self, ...) end

    local promise = same_character(editor) and func(self, ...)
      or Promise.rejected("official_editor_identity_changed")
    if write_tracker then
      -- Native MasteryService catches failures into a resolved error object.
      local completion = promise:next(function (result)
        return not not (result and result.body and result.body.gear)
      end)
      write_tracker(editor.player, "marks", completion)
    end
    return promise
  end)

  mod:hook("InventoryBackgroundView", "event_discard_items", function (func, self, gear_ids)
    local editor = views[self]
    if not editor then return func(self, gear_ids) end

    local function delete_items()
      if not same_character(editor) then return Promise.rejected("official_editor_identity_changed") end
      return Managers.data_service.gear:delete_gear_batch(gear_ids)
    end
    local equipped = self:_equip_local_changes()
    local deleted = equipped and equipped:next(delete_items) or delete_items()

    -- Track the entire equip-then-delete chain from its creation, including
    -- the period in which no delete request has been issued yet.
    if write_tracker then write_tracker(editor.player, "discard", deleted) end
    deleted:next(function (result)
      local rewards = {}
      for _, operation in ipairs(result or {}) do
        for _, reward in ipairs(operation.rewards) do
          rewards[reward.type] = (rewards[reward.type] or 0) + reward.amount
        end
        if operation.gearId then self._inventory_items[operation.gearId] = nil end
      end
      if next(rewards) then
        Managers.event:trigger("event_force_wallet_update")
        for currency, amount in pairs(rewards) do
          Managers.event:trigger("event_add_notification_message", "currency", { currency = currency, amount = amount })
        end
      end
      self:_update_loadout_validation()
    end)
    return deleted
  end)
end

owner_mod._module_OfficialEditor = OfficialEditor
return OfficialEditor
