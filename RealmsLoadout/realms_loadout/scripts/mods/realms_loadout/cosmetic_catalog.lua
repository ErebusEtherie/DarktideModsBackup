local mod = get_mod("realms_loadout")
local MasterItems = require("scripts/backend/master_items")
local Items = require("scripts/utilities/items")
local CrimesCompabilityMapping = require("scripts/settings/character/crimes_compability_mapping")

local CosmeticCatalog = {}
local GEAR_PREFIX = "realms_local_cosmetic_"
local SUPPORTED_SLOTS = {
  slot_gear_head = true,
  slot_gear_upperbody = true,
  slot_gear_lowerbody = true,
  slot_gear_extra_cosmetic = true,
  slot_character_title = true,
  slot_insignia = true,
  slot_portrait_frame = true,
  slot_companion_gear_full = true,
  slot_animation_end_of_round = true,
  slot_animation_emote_1 = true,
  slot_animation_emote_2 = true,
  slot_animation_emote_3 = true,
  slot_animation_emote_4 = true,
  slot_animation_emote_5 = true,
}

function CosmeticCatalog.supports_slot(slot_name)
  return SUPPORTED_SLOTS[slot_name] == true
end

local function fits_slot(item, slot_name)
  if type(item) ~= "table" then return false end
  local slots = item.slots
  return slots == slot_name or type(slots) == "table" and table.contains(slots, slot_name)
end

local function make_item(id, slot_name)
  local gear = { masterDataInstance = { id = id }, slots = { slot_name } }
  local item = MasterItems.get_item_instance(gear, GEAR_PREFIX .. slot_name .. "_" .. id)
  if item then
    rawset(item, "__local_item", true)
    rawset(item, "__local_cosmetic", true)
  end
  return item
end

function CosmeticCatalog.is_local_item(item)
  if type(item) ~= "table" then return false end
  local id = item.gear_id or item.__gear_id
  return item.__local_cosmetic == true or type(id) == "string" and string.sub(id, 1, #GEAR_PREFIX) == GEAR_PREFIX
end

function CosmeticCatalog.items_for_slot(profile, slot_name, owned)
  local result = {}
  if not CosmeticCatalog.supports_slot(slot_name) then return result end
  local cross_archetype = mod:get("allow_all_archetype_cosmetics")
  local backstory = profile.lore and profile.lore.backstory
  local raw_crime = backstory and backstory.crime
  local crime = CrimesCompabilityMapping[raw_crime] or raw_crime
  for id, item in pairs(MasterItems.get_cached() or {}) do
    if (not owned or owned[id]) and fits_slot(item, slot_name) and (not item.crimes or not next(item.crimes) or table.contains(item.crimes, crime)) then
      local restrictions = cross_archetype and { genders = item.genders, breeds = item.breeds } or item
      if Items.is_item_compatible_with_profile(restrictions, profile) then
        local instance = make_item(id, slot_name)
        if instance then result[#result + 1] = instance end
      end
    end
  end
  return result
end

function CosmeticCatalog.local_item_instance_from_data(profile, item_data, slot_name)
  local id = item_data and item_data.id
  if type(id) ~= "string" or not CosmeticCatalog.supports_slot(slot_name) then return nil end
  local definitions = MasterItems.get_cached()
  local item = definitions and rawget(definitions, id)
  if item and fits_slot(item, slot_name) then return make_item(id, slot_name) end
end

return CosmeticCatalog
