local mod = get_mod("realms_loadout")
if mod._ui_class_RealmsInventoryCosmeticsView then return mod._ui_class_RealmsInventoryCosmeticsView end

local Native = require("scripts/ui/views/inventory_cosmetics_view/inventory_cosmetics_view")
local Definitions = require("scripts/ui/views/inventory_cosmetics_view/inventory_cosmetics_view_definitions")
local Storage = require("realms_loadout/scripts/mods/realms_loadout/storage")
local Promise = require("scripts/foundation/utilities/promise")
local PromiseContainer = require("scripts/utilities/ui/promise_container")
local UISoundEvents = require("scripts/settings/ui/ui_sound_events")
local CosmeticCatalog = require("realms_loadout/scripts/mods/realms_loadout/cosmetic_catalog")
local View = class("RealmsInventoryCosmeticsView", "InventoryCosmeticsView")
local Inspect = require("realms_loadout/scripts/mods/realms_loadout/official_ui/cosmetics_inspect_view")
local init_grid = require("realms_loadout/scripts/mods/realms_loadout/official_ui/private_grid_init")
View.cb_on_inspect_pressed = Inspect.open_from
View._setup_item_grid = require("realms_loadout/scripts/mods/realms_loadout/official_ui/private_item_grid")
mod._ui_class_RealmsInventoryCosmeticsView = View
local equip_sounds = {
  slot_gear_lowerbody = UISoundEvents.apparel_equip,
  slot_gear_upperbody = UISoundEvents.apparel_equip,
  slot_portrait_frame = UISoundEvents.apparel_equip_frame,
  slot_insignia = UISoundEvents.apparel_equip_frame,
  slot_character_title = UISoundEvents.title_equip,
}

function View:init(settings, context)
  self._preview_profile_equipped_items = context.preview_profile_equipped_items
  self._current_profile_equipped_items = context.current_profile_equipped_items or {}
  self._is_readonly = context.is_readonly
  self._sort_options = {}
  self._debug = context.debug
  self._hide_item_source_in_tooltip = true
  self._can_purchase_premium_items = not Managers.ui:view_active("lobby_view")
  self._promise_container = PromiseContainer:new()

  init_grid(self, Definitions, settings, context, "cosmetics_view_preview_character")

  if not self._debug then
    self._selected_slot = context.selected_slot
    self._initial_rotation = context.initial_rotation
    self._disable_rotation_input = context.disable_rotation_input
    self._animation_event_name_suffix = context.animation_event_name_suffix
    self._animation_event_variable_data = context.animation_event_variable_data
    self._companion_animation_event_variable_data = context.companion_animation_event_variable_data or context.animation_event_variable_data
    self.item_type = context.item_type
    self._camera_zoomed_in = true
    self._initialize_zoom = self._selected_slot.slot_type == "gear"
  else
    self._selected_slot = { name = "slot_gear_upperbody" }
    self._initial_rotation = 0
  end

  self._zoom_level = 1
  self._zoom_speed = 0
  self._pass_input = false
  self._pass_draw = false
  self._parent = context.parent
  self._telemetry_id = table.nested_get(self, "_selected_slot", "name")
end

function View:_fetch_inventory_items(slot)
  self._can_purchase_premium_items = false
  local profile = self._presentation_profile
  local owned
  if not mod:get("use_local_cosmetic_catalog") then owned = Storage.loadouts_data(self._parent._presentation_profile).owned_cosmetics or {} end
  self._premium_rotation_ends_at = nil
  local items = CosmeticCatalog.items_for_slot(profile, slot.name, owned)
  self._inventory_items = items
  self._cosmetic_layout = self:_prepare_cosmetic_layout_data({ items, {}, {}, {} })
  return Promise.resolved()
end

function View:_achievement_items(slot_name)
  return {}
end

function View:_get_item_from_inventory(wanted)
  local gear_id = wanted.gear_id
  if not gear_id then return Native._get_item_from_inventory(self, wanted) end
  local is_local = CosmeticCatalog.is_local_item(wanted)
  local same_cosmetic
  for _, item in ipairs(self._inventory_items) do
    if item.gear_id == gear_id then return item end
    if item.name == wanted.name and CosmeticCatalog.is_local_item(item) ~= is_local then same_cosmetic = item end
  end
  return same_cosmetic or wanted
end

function View:_equip_item(slot_name, item)
  if self._parent._destroyed or self._parent._rl_preset_id ~= self._rl_preset_id then return end
  if self._equip_button_status ~= "equip" or self._is_readonly or self:profile_preset_handling_input() then return end
  local equipped = self:equipped_item_in_slot(slot_name)
  if equipped and equipped.gear_id == item.gear_id and (item.gear_id or equipped.name == item.name) then return end
  self._has_equipped_item = true
  self:_play_sound(equip_sounds[slot_name] or UISoundEvents.apparel_equip_small)
  self._parent:event_inventory_view_equip_item(slot_name, item)
end

function View:_handle_back_pressed()
  Managers.ui:close_view(self.view_name)
end

function View:profile_preset_handling_input()
  return self.closing_view or self._context.inventory_page.closing_view or self._parent.closing_view
    or self._parent:profile_preset_handling_input()
end

return View
