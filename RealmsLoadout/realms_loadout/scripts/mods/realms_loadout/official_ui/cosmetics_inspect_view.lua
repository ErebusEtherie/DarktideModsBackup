local mod = get_mod("realms_loadout")
if mod._ui_class_RealmsCosmeticsInspectView then return mod._ui_class_RealmsCosmeticsInspectView end

require("scripts/ui/views/cosmetics_inspect_view/cosmetics_inspect_view")
local BaseView = require("scripts/ui/views/base_view")
local Definitions = require("scripts/ui/views/cosmetics_inspect_view/cosmetics_inspect_view_definitions")
local ItemSlotSettings = require("scripts/settings/item/item_slot_settings")
local MasterItems = require("scripts/backend/master_items")
local Items = require("scripts/utilities/items")
local ProfileUtils = require("scripts/utilities/profile_utils")
local View = class("RealmsCosmeticsInspectView", "CosmeticsInspectView")
mod._ui_class_RealmsCosmeticsInspectView = View

function View:init(settings, context)
  self._context = context
  self._preview_player = context.player
  self._unique_id = self.__class_name .. "_" .. string.gsub(tostring(self), "table: ", "")
  self._zoom_level, self._zoom_speed = 1, 0

  local item = context.preview_item
  if item and item.gear then
    item = MasterItems.create_preview_item_instance(item)
  elseif item then
    item = table.clone_instance(item)
  end
  self._preview_item = item
  if context.use_store_appearance then
    self:_apply_store_appearance()
  else
    self:_apply_default_appearance()
  end

  self._disable_zoom = true
  if item then
    self._initial_rotation = context.initial_rotation
    self._disable_rotation_input = context.disable_rotation_input
    self._animation_event_variable_data = context.animation_event_variable_data
    self._companion_animation_event_variable_data = context.companion_animation_event_variable_data
    self._disable_zoom = not not context.disable_zoom
    local profile = context.profile
    self._mannequin_profile = ProfileUtils.create_mannequin_profile(item.items and item.items[1] or item, profile)
    local slot_name = context.slot_name or (item.slots and item.slots[1])
    self._selected_slot = slot_name and ItemSlotSettings[slot_name]
    if not self._initial_rotation and slot_name == "slot_gear_extra_cosmetic" then
      self._initial_rotation = math.pi
    end
    if context.preview_with_gear and profile then
      self._preview_profile = profile
      self._gear_profile = table.clone_instance(profile)
      self._gear_profile.character_id = "cosmetics_view_preview_character"
    end
    for _, sub_item in ipairs(item.items or {}) do
      local slot = sub_item.slots[1]
      if slot then
        self._mannequin_profile.loadout[slot] = sub_item
        if self._gear_profile then self._gear_profile.loadout[slot] = sub_item end
      end
    end
    if slot_name then
      self._mannequin_profile.loadout[slot_name] = item
      if self._gear_profile then self._gear_profile.loadout[slot_name] = item end
    end
    self._previewed_with_gear = false
    self._presentation_profile = self._mannequin_profile
    if item.item_type == "SET" then
      self._camera_focus_slot_name = "slot_gear_upperbody"
      self._zoom_level = 0
    end
  end

  BaseView.init(self, Definitions, settings, context)
  self._pass_input, self._pass_draw = false, false
  self._parent = context.parent
end

function View.open_from(inventory)
  local item = inventory._previewed_item
  if not item then return end
  local item_type = item.item_type
  local weapon_details = item_type == "WEAPON_MELEE" or item_type == "WEAPON_RANGED" or item_type == "GADGET"
  local view_name = weapon_details and "realms_inventory_weapon_details_view" or "realms_cosmetics_inspect_view"
  if Managers.ui:view_active(view_name) then return end
  local context = { parent = inventory._parent, preview_item = item, player = inventory._preview_player }
  if not weapon_details then
    local skin = item_type == "WEAPON_SKIN"
    local visual = skin and Items.weapon_skin_preview_item(item, true) or item
    local profile = inventory._presentation_profile
    local archetypes = visual.archetypes
    context.preview_with_gear = item_type ~= "COMPANION_GEAR_FULL" and
      (not archetypes or #archetypes == 0 or table.array_contains(archetypes, profile.archetype.name))
    context.profile, context.preview_item = profile, visual
    if skin then
      profile = context.preview_with_gear and table.clone_instance(profile) or ProfileUtils.create_mannequin_profile(visual, profile)
      context.profile, context.wield_slot = profile, visual.slots[1]
      profile.loadout[context.wield_slot] = visual
      context.disable_zoom, context.state_machine = true, profile.archetype.inventory_state_machine
      context.animation_event = visual.inventory_animation_event or "inventory_idle_default"
    else
      context.use_store_appearance = inventory._previewed_element and inventory._previewed_element.premium_offer
    end
  end
  Managers.ui:open_view(view_name, nil, nil, nil, nil, context)
  inventory._inpect_view_opened = view_name
end

function View:_handle_back_pressed()
  Managers.ui:close_view(self.view_name)
end

return View
