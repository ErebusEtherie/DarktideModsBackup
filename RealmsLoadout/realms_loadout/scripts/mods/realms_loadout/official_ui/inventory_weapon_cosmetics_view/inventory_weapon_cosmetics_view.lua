local mod = get_mod("realms_loadout")
if mod._ui_class_RealmsInventoryWeaponCosmeticsView then return mod._ui_class_RealmsInventoryWeaponCosmeticsView end

require("scripts/ui/views/inventory_weapon_cosmetics_view/inventory_weapon_cosmetics_view")
local Definitions = require("scripts/ui/views/inventory_weapon_cosmetics_view/inventory_weapon_cosmetics_view_definitions")
local Items = require("scripts/utilities/items")
local MasterItems = require("scripts/backend/master_items")
local PromiseContainer = require("scripts/utilities/ui/promise_container")
local Storage = require("realms_loadout/scripts/mods/realms_loadout/storage")
local Promise = require("scripts/foundation/utilities/promise")
local Catalog = require("realms_loadout/scripts/mods/realms_loadout/weapon_cosmetic_catalog")
local View = class("RealmsInventoryWeaponCosmeticsView", "InventoryWeaponCosmeticsView")
local Inspect = require("realms_loadout/scripts/mods/realms_loadout/official_ui/cosmetics_inspect_view")
local init_grid = require("realms_loadout/scripts/mods/realms_loadout/official_ui/private_grid_init")
View.cb_on_inspect_pressed = Inspect.open_from
View._setup_item_grid = require("realms_loadout/scripts/mods/realms_loadout/official_ui/private_item_grid")

function View:init(settings, context)
  self._unique_id = self.__class_name .. "_" .. string.gsub(tostring(self), "table: ", "")
  self._parent = context.parent
  self._promise_container = PromiseContainer:new()
  self._visibility_toggled_on = true
  self._selected_item = context.preview_item
  self._is_loading = false
  self._can_purchase_premium_items = false

  local selected_item = self._selected_item
  if selected_item then
    self._presentation_item = MasterItems.get_ui_item_instance(selected_item)
    local trinket_name = Items.get_current_equipped_trinket(selected_item)
    local skin_name = selected_item.slot_weapon_skin
    if not skin_name and selected_item.__gear and selected_item.__gear.masterDataInstance then
      local overrides = selected_item.__gear.masterDataInstance.overrides
      skin_name = overrides and overrides.slot_weapon_skin
    end
    if skin_name == "" then skin_name = nil end

    self._selected_weapon_skin_name = skin_name
    self._equipped_weapon_skin_name = skin_name
    self._starting_weapon_skin_name = skin_name
    if Items.is_real_trinket(trinket_name) then
      self._selected_weapon_trinket_name = trinket_name
      self._equipped_weapon_trinket_name = trinket_name
      self._starting_weapon_trinket_name = trinket_name
      self:_apply_preview_weapon_cosmetics(self._presentation_item, skin_name, trinket_name)
    end
  end

  init_grid(self, Definitions, settings, context)

  self._grow_direction = "down"
  self._always_visible_widget_names = Definitions.always_visible_widget_names
  self._min_zoom = -0.45
  self._max_zoom = 4
  self._weapon_zoom_fraction = self._min_zoom
  self._weapon_zoom_target = self._min_zoom
  self._pass_input = false
  self._pass_draw = false
end

function View:_fetch_inventory_items()
  self._can_purchase_premium_items = false
  local owned
  if not mod:get("use_local_cosmetic_catalog") then owned = Storage.loadouts_data(self._parent._presentation_profile).owned_cosmetics or {} end
  self._premium_rotation_ends_at = nil
  Catalog.populate_view(self, owned)
  return Promise.resolved()
end

function View:_achievement_items() return {} end

function View:_equip_items_on_server()
  return Catalog.save_view(self)
end

function View:on_back_pressed()
  Managers.ui:close_view(self.view_name)
end
View._cb_on_close_pressed = View.on_back_pressed

mod._ui_class_RealmsInventoryWeaponCosmeticsView = View
return View
