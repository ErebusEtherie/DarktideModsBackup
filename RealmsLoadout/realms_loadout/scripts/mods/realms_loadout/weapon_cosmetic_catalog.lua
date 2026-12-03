local mod = get_mod("realms_loadout")
if mod._module_WeaponCosmeticCatalog then return mod._module_WeaponCosmeticCatalog end

local MasterItems = require("scripts/backend/master_items")
local Items = require("scripts/utilities/items")
local Promise = require("scripts/foundation/utilities/promise")
local WeaponCatalog = mod:io_dofile("realms_loadout/scripts/mods/realms_loadout/weapon_catalog")
local Catalog = {}

function Catalog.populate_view(view, owned)
  local by_slot = {
    slot_weapon_skin = { items = { { empty_item = true } } },
    slot_trinket_1 = { items = { { empty_item = true } } },
  }
  local inventory = {}
  for id, master in pairs(MasterItems.get_cached()) do
    local slot
    if master.item_type == "WEAPON_SKIN" and master.slots and table.contains(master.slots, "slot_weapon_skin")
      and view:_item_valid_by_current_pattern(master) then
      slot = "slot_weapon_skin"
    elseif master.item_type == "WEAPON_TRINKET" and master.slots and Items.is_real_trinket(id)
      and (table.contains(master.slots, "slot_trinket_1") or table.contains(master.slots, "slot_trinket_2")) then
      slot = "slot_trinket_1"
    end

    if slot and (not owned or owned[id]) then
      local item = MasterItems.get_item_instance({ masterDataInstance = { id = id } }, "realms_local_weapon_cosmetic_" .. id)
      local entries = by_slot[slot].items
      entries[#entries + 1] = { item = item }
      inventory[#inventory + 1] = item
      if view:equipped_item_name_in_slot(slot) == id then
        if slot == "slot_weapon_skin" then view._equipped_weapon_skin = item else view._equipped_weapon_trinket = item end
      end
    end
  end
  view._items_by_slot = by_slot
  view._inventory_items = inventory
end

function Catalog.save_view(view)
  if not mod:is_enabled() then return end
  local player = view._rl_player or view._preview_player
  local current = view._selected_item
  local skin, trinket = view._equipped_weapon_skin_name, view._equipped_weapon_trinket_name
  if skin == view._starting_weapon_skin_name and trinket == view._starting_weapon_trinket_name then return end
  local parent = view._parent
  if not parent or parent.__deleted or parent._destroyed or parent._rl_preset_id ~= view._rl_preset_id
    or not player or player.__deleted or not Managers.player or Managers.player:local_player_safe(1) ~= player
    or not WeaponCatalog.is_local_weapon(current) then return end

  local profile = view._presentation_profile
  if not profile or profile.character_id ~= player:character_id() then return end
  local ok, updated, reason = pcall(WeaponCatalog.apply_local_weapon_cosmetics, profile, current, {
    skin_name = skin, trinket_name = trinket,
  })
  if not ok or not updated then
    mod:warning("Could not save local weapon cosmetics: %s", tostring(ok and reason or updated))
    mod:notify(mod:localize("shrine_save_error"))
    return
  end

  parent:event_weapon_cosmetic_updated(updated)

  -- Release this view's icon requests before refreshing its inventory selector.
  local selector = view._context and view._context.weapon_selector
  return Promise.resolved():next(function()
    if parent.__deleted or parent._destroyed or parent._rl_preset_id ~= view._rl_preset_id then return end
    if Managers.ui then Managers.ui:item_icon_updated(updated) end
    if selector then
      if not selector.__deleted and not selector._destroyed then selector:event_replace_list_item(updated) end
    end
  end)
end

mod._module_WeaponCosmeticCatalog = Catalog
return Catalog
