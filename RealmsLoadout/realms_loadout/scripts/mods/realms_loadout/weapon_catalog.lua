local mod = get_mod("realms_loadout")
if mod._module_WeaponCatalog then return mod._module_WeaponCatalog end

local MasterItems = require("scripts/backend/master_items")
local Items = require("scripts/utilities/items")
local WeaponTraitTemplates = require("scripts/settings/equipment/weapon_traits/weapon_trait_templates")
local WeaponUnlockSettings = require("scripts/settings/weapon_unlock/weapon_unlock_settings")

local LocalFiles = mod:io_dofile("realms_loadout/scripts/mods/realms_loadout/local_files")

local WeaponCatalog = {}

-- Shared by the forge editor and loadout transaction admission.
WeaponCatalog.MAX_MODIFIER_SLOTS = 99

local warned_ui_icons = {}

local function available_ui_icon(icon)
  return type(icon) == "string" and icon ~= "" and Application.can_get_resource("material", icon)
end

-- Saved master-item snapshots can outlive renamed game resources. Resolve only
-- presentation data here; never replace or migrate the stored weapon itself.
function WeaponCatalog.ui_icon(item)
  local name = item.name or item.id
  local current = name and MasterItems.get_item(name)

  if current and available_ui_icon(current.hud_icon) then
    return current.hud_icon
  end

  if available_ui_icon(item.hud_icon) then
    return item.hud_icon
  end

  local fallback = "content/ui/materials/icons/weapons/hud/debug_primary"
  local icon = available_ui_icon(fallback) and fallback or nil
  local warning_key = tostring(name) .. ":" .. tostring(item.hud_icon) .. ":" .. tostring(icon)

  if not warned_ui_icons[warning_key] then
    warned_ui_icons[warning_key] = true
    mod:warning("RL weapon UI icon unavailable: item=%s saved=%s fallback=%s", tostring(name), tostring(item.hud_icon), tostring(icon))
  end

  return icon
end

local function hidden_ui_icon()
  return false
end

-- Native list blueprints retain their default icon when element.icon is nil.
-- Hide only the affected instance pass, before its first draw.
function WeaponCatalog.hide_unavailable_grid_icons(grid)
  for _, widget in ipairs(grid:widgets()) do
    local element = widget.content.element

    if element and (element.widget_type == "credits_goods_item" or element.widget_type == "weapon_mark") and not element.icon then
      for _, pass in ipairs(widget.passes) do
        if pass.value_id == "icon" then
          pass.visibility_function = hidden_ui_icon
        end
      end
    end
  end
end

local CATALOG_VERSION = 1

local WEAPON_SLOTS = {
  slot_primary = true,
  slot_secondary = true,
}

local HUMAN_BREED = "human"
local CRYPTIC_BREED = "cryptic"
local HUMAN_WEAPON_SOURCE_PREFIX = "realms_human_weapon_"

local function is_human_like_breed(breed)
  return breed == HUMAN_BREED or breed == CRYPTIC_BREED
end


local FORGE_OBTAIN_RARITY = 6
local FORGE_OBTAIN_CHARACTER_LEVEL = 1
local FORGE_OBTAIN_SOURCE_PREFIX = "realms_"


local function base_dir()
  return LocalFiles.base_dir()
end

local function sanitize_value(value, seen, depth)
  local value_type = type(value)

  if value_type == "table" then
    if depth > 12 or seen[value] then
      return nil
    end

    seen[value] = true

    local result = {}

    for key, child in pairs(value) do
      local safe_key = sanitize_value(key, seen, depth + 1)
      local safe_child = sanitize_value(child, seen, depth + 1)

      if safe_key ~= nil and safe_child ~= nil then
        result[safe_key] = safe_child
      end
    end

    seen[value] = nil

    return result
  elseif value_type == "function" or value_type == "userdata" or value_type == "thread" or value_type == "cdata" then
    return nil
  end

  return value
end

local function new_forge_source_gear_id()
  local ok, generated = pcall(math.uuid)
  local uuid

  if ok and generated then
    uuid = tostring(generated)
  else
    uuid = tostring(os.time() or 0)

    local sequence = tonumber(mod._forge_obtain_sequence) or 0

    sequence = sequence + 1
    mod._forge_obtain_sequence = sequence

    uuid = uuid .. "_" .. tostring(sequence)
  end

  if string.sub(uuid, 1, #FORGE_OBTAIN_SOURCE_PREFIX) ~= FORGE_OBTAIN_SOURCE_PREFIX then
    uuid = FORGE_OBTAIN_SOURCE_PREFIX .. uuid
  end

  return uuid
end

local function copy_selected_forge_slots(slots)
  local selected = {}

  if type(slots) ~= "table" then
    return selected
  end

  for i = 1, #slots do
    local slot = slots[i]

    if type(slot) == "table" and slot.id ~= nil and slot.id ~= "" then
      local copied_slot = {
        id = slot.id,
        rarity = slot.rarity or 0
      }

      if slot.value ~= nil then
        copied_slot.value = slot.value
      end

      selected[#selected + 1] = copied_slot
    end
  end

  return selected
end

local function valid_forge_traits(slots)
  local valid = {}

  if type(slots) ~= "table" then
    return valid
  end

  for i = 1, #slots do
    local slot = slots[i]

    if type(slot) == "table" and slot.id ~= nil and slot.id ~= "" then
      local trait_item = MasterItems.get_item(slot.id)
      local trait_name = trait_item and trait_item.trait

      if trait_name and WeaponTraitTemplates[trait_name] then
        valid[#valid + 1] = {
          id = slot.id,
          rarity = slot.rarity or 0
        }

        if slot.value ~= nil then
          valid[#valid].value = slot.value
        end
      end
    end
  end

  return valid
end


local function copy_forge_base_stats(base_stats, stat_cap)
  local copied_stats = {}

  if type(base_stats) ~= "table" then
    return copied_stats
  end

  stat_cap = tonumber(stat_cap) or 1
  stat_cap = math.min(1, math.max(0, stat_cap))

  for i = 1, #base_stats do
    local stat = base_stats[i]

    if type(stat) == "table" and stat.name ~= nil and stat.name ~= "" then
      local value = tonumber(stat.value) or 0

      value = math.floor(math.min(stat_cap, math.max(0, value)) * 100 + 0.5) / 100

      copied_stats[#copied_stats + 1] = {
        name = stat.name,
        value = value
      }
    end
  end

  return copied_stats
end

local function forge_weapon_levels(item_type, base_stats)
  local item = { item_type = item_type, base_stats = base_stats }
  item.baseItemLevel = Items.total_stats_value(item) or 0
  local power = Items.expertise_level(item, true, true)
  return item.baseItemLevel, tonumber(power)
end

local function first_forge_slot_name(slots)
  local slot_list = slots

  if type(slot_list) ~= "table" then
    slot_list = slot_list and { slot_list } or {}
  end

  for i = 1, #slot_list do
    local slot_name = slot_list[i]

    if WEAPON_SLOTS[slot_name] then
      return slot_name
    end
  end

  return nil
end

local function character_id(profile)
  local archetype = profile and profile.archetype

  return profile and profile.character_id
    or type(archetype) == "table" and archetype.name
    or archetype
    or "unknown"
end

local function catalog_path(profile)
  return base_dir() .. "/weapon_catalog_" .. character_id(profile) .. ".json"
end

local function attach_by_source(catalog)
  if not catalog then
    return catalog
  end

  catalog.items = catalog.items or {}
  catalog.by_source = {}

  for i = 1, #catalog.items do
    local item = catalog.items[i]

    if item and item.source_gear_id then
      if item.origin ~= "official" and item.origin ~= "local" and item.origin ~= "external" then
        if tostring(item.source_gear_id):match("^realms_") then
          item.origin = "local"
        else
          item.origin = "official"
        end
      end

      catalog.by_source[item.source_gear_id] = item
    end
  end

  return catalog
end

local function normalize_list(value)
  if type(value) ~= "table" then
    return value and { value } or {}
  end

  return value
end

local function human_archetype_names()
  local Archetypes = require("scripts/settings/archetype/archetypes")
  local names = {}

  if type(Archetypes) == "table" then
    for archetype_name, archetype in pairs(Archetypes) do
      if type(archetype) == "table" and is_human_like_breed(archetype.breed) then
        names[#names + 1] = archetype_name
      end
    end
  end

  table.sort(names)

  return names
end

local function human_weapon_levels_by_name()
  local human_archetypes = human_archetype_names()
  local archetype_names = {}

  for i = 1, #human_archetypes do
    archetype_names[human_archetypes[i]] = true
  end

  local levels = {}

  for archetype_name, level_unlocks in pairs(WeaponUnlockSettings or {}) do
    if archetype_names[archetype_name] and type(level_unlocks) == "table" then
      for weapon_level, weapon_list in ipairs(level_unlocks) do
        if type(weapon_list) == "table" then
          for i = 1, #weapon_list do
            local weapon_name = weapon_list[i]
            local previous_level = levels[weapon_name]

            if not previous_level or weapon_level < previous_level then
              levels[weapon_name] = weapon_level
            end
          end
        end
      end
    end
  end

  return levels
end

local function is_human_weapon_master_item(master_item)
  if type(master_item) ~= "table" then
    return false
  end

  local slots = normalize_list(master_item.slots)

  for i = 1, #slots do
    if WEAPON_SLOTS[slots[i]] then
      local breeds = normalize_list(master_item.breeds)

      for i = 1, #breeds do
        if is_human_like_breed(breeds[i]) then
          return true
        end
      end

      return false
    end
  end

  return false
end

local function build_human_weapon_entries()
  local human_archetypes = human_archetype_names()
  local levels_by_name = human_weapon_levels_by_name()
  local entries = {}

  for item_name, weapon_level in pairs(levels_by_name) do
    local master_item = MasterItems.get_item(item_name)

    if master_item and is_human_weapon_master_item(master_item) then
      local entry = sanitize_value(master_item, {}, 0) or {}

      entry.source_gear_id = HUMAN_WEAPON_SOURCE_PREFIX .. item_name
      entry.id = master_item.name or item_name
      entry.name = master_item.name or item_name
      entry.slots = normalize_list(master_item.slots)
      entry.origin = "official"
      entry.unrestricted_human = true
      entry.weapon_level_requirement = weapon_level or 1
      entry.__master_item = table.clone_instance(entry)
      entry.__master_item.archetypes = table.clone_instance(human_archetypes)
      entry.__master_item.breeds = { HUMAN_BREED, CRYPTIC_BREED }
      entry.archetypes = table.clone_instance(human_archetypes)
      entry.breeds = { HUMAN_BREED, CRYPTIC_BREED }

      entries[#entries + 1] = entry
    end
  end

  table.sort(entries, function (a, b)
    return (a.name or "") < (b.name or "")
  end)

  return entries
end

local function entry_from_official_item(item)
  if type(item) ~= "table" then
    return nil
  end

  local source_gear_id = item.gear_id

  if not source_gear_id then
    return nil
  end

  local slots = item.slots

  if type(slots) ~= "table" then
    slots = slots and { slots } or {}
  end

  local is_weapon = false

  for i = 1, #slots do
    if WEAPON_SLOTS[slots[i]] then
      is_weapon = true

      break
    end
  end

  if not is_weapon then
    return nil
  end

  local gear_data = item.gear or item.__gear
  local master_data = gear_data and gear_data.masterDataInstance
  local master_id = item.name or master_data and master_data.id

  if not master_id then
    return nil
  end

  local entry = sanitize_value(item, {}, 0) or {}

  entry.source_gear_id = source_gear_id
  entry.id = master_id
  entry.name = master_id
  entry.slots = sanitize_value(slots, {}, 0) or {}
  entry.overrides = master_data and master_data.overrides and sanitize_value(master_data.overrides, {}, 0) or item.overrides and sanitize_value(item.overrides, {}, 0) or nil
  entry.origin = "official"

  return entry
end

local function save_catalog(profile, catalog, initial)

  local path = catalog_path(profile)
  local disk_items = {}

  if type(catalog.items) == "table" then
    for i = 1, #catalog.items do
      local item = catalog.items[i]

      if type(item) == "table" and item.origin ~= "external" then
        disk_items[#disk_items + 1] = item
      end
    end
  end

  local disk_data = {
    version = catalog.version,
    generated_at = catalog.generated_at,
    initialized = catalog.initialized == true,
    items = disk_items,
  }

  local write = initial and LocalFiles.write_new_json or LocalFiles.write_json
  return write(path, disk_data)
end

-- Canonical stat orders are cached in a small side file so weapons this
-- character no longer owns (but another character still does) keep their order.
local BASE_STAT_ORDER_CACHE_FILE = "base_stat_orders.json"

local function base_stat_order_cache_path()
  return base_dir() .. "/" .. BASE_STAT_ORDER_CACHE_FILE
end

local function persist_base_stat_orders()
  if mod._base_stat_orders_dirty then
    local saved, reason = LocalFiles.write_json(base_stat_order_cache_path(), mod._base_stat_orders)
    if saved then mod._base_stat_orders_dirty = nil
    else mod:warning("Could not save weapon base stat order: %s", tostring(reason)) end
  end
end

local function commit_items(profile, catalog, items)
  local staged = table.shallow_copy(catalog)
  staged.items = items
  staged.generated_at = os.time()
  local saved, reason = save_catalog(profile, staged)
  if not saved then return false, reason end
  mod._weapon_catalog_cache = attach_by_source(staged)
  mod._weapon_catalog_character_id = character_id(profile)
  persist_base_stat_orders()
  return true
end

local function load_base_stat_orders()
  if type(mod._base_stat_orders) == "table" then
    return mod._base_stat_orders
  end

  local orders = LocalFiles.read_json(base_stat_order_cache_path())

  if type(orders) ~= "table" then
    orders = {}
  end

  mod._base_stat_orders = orders

  return orders
end

local function remember_base_stat_order(orders, master_id, stats)
  if type(master_id) ~= "string" or type(stats) ~= "table" or #stats == 0 then
    return false
  end

  local names = {}

  for i = 1, #stats do
    local stat = stats[i]

    if type(stat) == "table" and type(stat.name) == "string" then
      names[#names + 1] = stat.name
    end
  end

  if #names == 0 then
    return false
  end

  local existing = orders[master_id]

  if type(existing) == "table" and #existing == #names then
    local same = true

    for i = 1, #names do
      if existing[i] ~= names[i] then
        same = false

        break
      end
    end

    if same then
      return false
    end
  end

  orders[master_id] = names

  return true
end

-- The five base stats of a weapon are stored as an array and displayed in array
-- order. Official items carry them in the game's canonical order, while the
-- forge used to invent an alphabetical one. Copy the order from an official item
-- of the same master id, exactly like the vanilla weapon marks view does.
local function base_stat_order_from_entry(entry)
  local stats = entry and entry.overrides and entry.overrides.base_stats

  if type(stats) ~= "table" or #stats == 0 then
    stats = entry and entry.__master_item and entry.__master_item.base_stats
  end

  if type(stats) ~= "table" or #stats == 0 then
    return nil
  end

  local order = {}

  for i = 1, #stats do
    local stat = stats[i]

    if type(stat) == "table" and type(stat.name) == "string" then
      order[stat.name] = order[stat.name] or i
    end
  end

  return order
end

local function reorder_base_stats(base_stats, order)
  if type(base_stats) ~= "table" or type(order) ~= "table" or #base_stats < 2 then
    return false
  end

  table.sort(base_stats, function (a, b)
    local a_name = type(a) == "table" and a.name or nil
    local b_name = type(b) == "table" and b.name or nil
    local a_order = a_name and order[a_name] or nil
    local b_order = b_name and order[b_name] or nil

    if a_order ~= b_order then
      if a_order == nil then
        return false
      elseif b_order == nil then
        return true
      end

      return a_order < b_order
    end

    return tostring(a_name) < tostring(b_name)
  end)
end

-- Reorders the local entries of a catalog so their base stats follow the order
-- of an official item of the same master id.
local function migrate_base_stat_order(catalog)
  if type(catalog) ~= "table" or type(catalog.items) ~= "table" then
    return false
  end

  local orders = {}
  local cached = load_base_stat_orders()

  for i = 1, #catalog.items do
    local entry = catalog.items[i]

    if entry and entry.origin == "official" and type(entry.id) == "string" then
      local stats = entry.overrides and entry.overrides.base_stats

      if type(stats) ~= "table" or #stats == 0 then
        stats = entry.__master_item and entry.__master_item.base_stats
      end

      if remember_base_stat_order(cached, entry.id, stats) then
        mod._base_stat_orders_dirty = true
      end

      if not orders[entry.id] then
        orders[entry.id] = base_stat_order_from_entry(entry)
      end
    end
  end

  -- The persisted cache also covers master ids this catalog no longer holds.
  for master_id, names in pairs(cached) do
    if not orders[master_id] and type(names) == "table" and #names > 0 then
      local order = {}

      for i = 1, #names do
        order[names[i]] = i
      end

      orders[master_id] = order
    end
  end

  for _, entry in ipairs(catalog.items) do
    if entry.origin == "local" then
      local order = orders[entry.id]
      if order then
        reorder_base_stats(entry.overrides and entry.overrides.base_stats, order)
        reorder_base_stats(entry.__master_item and entry.__master_item.base_stats, order)
      end
    end
  end
end

-- Returns { [stat_name] = index } for the given master id, or nil when the
-- canonical order is not known yet.
function WeaponCatalog.base_stat_order(master_id)
  if type(master_id) ~= "string" then
    return nil
  end

  local orders = load_base_stat_orders()
  local names = orders[master_id]

  if type(names) ~= "table" or #names == 0 then
    return nil
  end

  local order = {}

  for i = 1, #names do
    order[names[i]] = i
  end

  return order
end

function WeaponCatalog.local_mode_enabled()
  -- Base weapon slots are always backed by the local weapon catalog.
  return true
end

function WeaponCatalog.reset_cache()
  mod._weapon_catalog_cache = nil
  mod._weapon_catalog_character_id = nil
end

function WeaponCatalog.allow_all_archetype_weapons_enabled()
  return mod:get("allow_all_archetype_weapons") == true
end

function WeaponCatalog.is_human_profile(profile)
  local archetype = profile and profile.archetype

  return archetype and is_human_like_breed(archetype.breed) or false
end

function WeaponCatalog.is_human_like_weapon(item)
  local breeds = normalize_list(item and item.breeds)

  if #breeds == 0 then
    return true
  end

  for i = 1, #breeds do
    if is_human_like_breed(breeds[i]) then
      return true
    end
  end

  return false
end

function WeaponCatalog.human_weapon_entries(profile)
  if not WeaponCatalog.is_human_profile(profile) then
    return {}
  end

  local catalog = WeaponCatalog.ensure_catalog(profile)

  if not catalog then
    return {}
  end

  local items
  for _, entry in ipairs(build_human_weapon_entries()) do
    if entry.source_gear_id and not catalog.by_source[entry.source_gear_id] then
      items = items or table.shallow_copy(catalog.items)
      items[#items + 1] = entry
    end
  end
  if items then
    catalog.items = items
    attach_by_source(catalog)
  end

  local entries = {}

  for i = 1, #catalog.items do
    local entry = catalog.items[i]

    if entry and entry.unrestricted_human and entry.removed ~= true then
      entries[#entries + 1] = entry
    end
  end

  return entries
end

-- Historical data migration. Local weapon entries used to get their master
-- snapshot's appearance fields overwritten from the overrides layer, which
-- cleared the official attachment tree when only an appearance slot changed.
-- Normalize old rows in memory. The next explicit catalog edit persists them.
local function migrate_local_master_snapshots(catalog)
  for _, entry in ipairs(catalog.items) do
    if entry.origin == "local" and entry.id and type(entry.__master_item) == "table" then
      local master = MasterItems.get_item(entry.id)
      if type(master) == "table" then
        for _, key in ipairs({ "attachments", "resource_dependencies" }) do
          if type(entry.__master_item[key]) ~= "table" and type(master[key]) == "table" then
            entry.__master_item[key] = table.clone_instance(master[key])
          end
        end
      end
    end
  end
end

function WeaponCatalog.load_catalog(profile)
  local catalog = LocalFiles.read_json(catalog_path(profile))
  if catalog == nil then return nil end
  catalog.synced = true
  attach_by_source(catalog)
  migrate_local_master_snapshots(catalog)
  migrate_base_stat_order(catalog)
  return catalog
end

function WeaponCatalog.sync_from_official(profile, inventory_items)
  local existing, reason = WeaponCatalog.load_catalog(profile)
  if existing or reason then return existing, reason end
  local items = {}
  for _, item in pairs(inventory_items) do
    local entry = entry_from_official_item(item)
    if entry then items[#items + 1] = entry end
  end
  if WeaponCatalog.is_human_profile(profile) then
    for _, entry in ipairs(build_human_weapon_entries()) do items[#items + 1] = entry end
  end
  table.sort(items, function(a, b) return a.name < b.name end)
  local catalog = attach_by_source({ version = CATALOG_VERSION, generated_at = os.time(), items = items, synced = true })
  local written, write_error = save_catalog(profile, catalog, true)
  if not written then return nil, write_error end
  migrate_base_stat_order(catalog)
  persist_base_stat_orders()
  mod._weapon_catalog_cache = catalog
  mod._weapon_catalog_character_id = character_id(profile)
  return catalog
end

function WeaponCatalog.ensure_catalog(profile)
  local profile_character_id = character_id(profile)

  if mod._weapon_catalog_cache and mod._weapon_catalog_character_id == profile_character_id and mod._weapon_catalog_cache.synced == true then
    return mod._weapon_catalog_cache
  end

  local previous = WeaponCatalog.load_catalog(profile)

  if previous and type(previous) == "table" and previous.items then
    mod._weapon_catalog_cache = previous
    mod._weapon_catalog_character_id = profile_character_id

    return previous
  end

  local empty = {
    version = CATALOG_VERSION,
    generated_at = 0,
    items = {},
    by_source = {},
    synced = false,
  }

  mod._weapon_catalog_cache = empty
  mod._weapon_catalog_character_id = profile_character_id

  return empty
end


local function merge_attachment_overrides(base_attachments, override_attachments)
  if type(base_attachments) ~= "table" or type(override_attachments) ~= "table" then
    return
  end

  if override_attachments.item ~= nil then
    base_attachments.item = override_attachments.item
  end

  local base_children = base_attachments.children

  if type(base_children) ~= "table" then
    base_children = {}
    base_attachments.children = base_children
  end

  local override_children = override_attachments.children

  if type(override_children) == "table" then
    for key, override_child in pairs(override_children) do
      if type(override_child) == "table" then
        local base_child = base_children[key]

        if type(base_child) ~= "table" then
          base_child = {}
          base_children[key] = base_child
        end

        merge_attachment_overrides(base_child, override_child)
      end
    end
  end
end
local function make_local_weapon_instance(entry, slot_name)
  if not entry or not entry.id then
    return nil
  end

  local overrides = entry.overrides and table.clone_instance(entry.overrides) or {}

  -- Trimmed wire entries and older local entries keep the instance level on the
  -- entry instead of in the override layer; feed those values into the
  -- overrides so the game's instance pipeline sees a complete item.
  local inherited_keys = { "rarity", "itemLevel", "baseItemLevel", "characterLevel" }

  for i = 1, #inherited_keys do
    local key = inherited_keys[i]

    if overrides[key] == nil and entry[key] ~= nil then
      overrides[key] = entry[key]
    end
  end

  if type(overrides.traits) == "table" then
    overrides.traits = valid_forge_traits(overrides.traits)
  end

  if type(overrides.perks) == "table" then
    overrides.perks = copy_selected_forge_slots(overrides.perks)
  end

  local local_gear_id = "realms_local_weapon_" .. tostring(slot_name) .. "_" .. tostring(entry.source_gear_id or entry.id)

  -- Build the item through the game's own instance pipeline. It clones the
  -- master definition and merges the override layer (base_stats, perks,
  -- traits, levels, appearance...), so no field has to be copied by hand.
  -- The previous hand-built instance only reproduced a fixed set of fields and
  -- lost every other override value - base_stats above all - as soon as the
  -- __master_item snapshot was trimmed from the wire payload.
  -- create_preview_item_instance() only reads __gear/__gear_id and returns a
  -- writable copy, which is what a Realms-local item needs.
  local instance = MasterItems.create_preview_item_instance({
    __gear = {
      slots = { slot_name },
      masterDataInstance = {
        id = entry.id,
        overrides = overrides,
      },
    },
    __gear_id = local_gear_id,
  })

  if not instance then
    return nil
  end

  -- create_preview_item_instance() assigns a fresh preview id and keeps the
  -- caller's id in __original_gear_id; Realms keys its slots on its own id.
  instance.__gear_id = local_gear_id
  instance.gear_id = local_gear_id
  instance.__is_preview_item = false
  instance.overrides = instance.__gear.masterDataInstance.overrides
  instance.gear = instance.__gear
  instance.__local_item = true
  instance.__local_weapon = true
  instance.__weapon_catalog_entry = entry

  -- Native items expose their resolved master through __index. Only fill missing catalog metadata.
  for key, value in pairs(entry) do
    if key ~= "overrides" and key ~= "__master_item" and key ~= "__gear" and key ~= "gear" and key ~= "gear_id" and key ~= "__gear_id"
        and key ~= "attachments" and key ~= "slot_weapon_skin" and instance[key] == nil then
      rawset(instance, key, type(value) == "table" and table.clone_instance(value) or value)
    end
  end

  instance.slots = { slot_name }

  return instance
end

function WeaponCatalog.make_local_weapon_instance(entry, slot_name)
  return make_local_weapon_instance(entry, slot_name)
end

function WeaponCatalog.local_item_instance_from_data(profile, item_data, slot_name)
  local catalog = WeaponCatalog.ensure_catalog(profile)
  local source_gear_id = item_data and item_data.source_gear_id
  local entry = catalog and catalog.by_source and source_gear_id and catalog.by_source[source_gear_id]

  if not entry then
    entry = {
      source_gear_id = source_gear_id or "saved_" .. tostring(slot_name) .. "_" .. tostring(item_data and item_data.id),
      id = item_data and item_data.id,
      name = item_data and item_data.id,
      slots = { slot_name },
      overrides = item_data and item_data.overrides,
    }
  elseif not entry.overrides and item_data and item_data.overrides then
    -- Older catalog entries may have no override layer at all. Rebuild from
    -- the saved snapshot without mutating the canonical catalog entry.
    entry = table.shallow_copy(entry)
    entry.overrides = item_data.overrides
  end

  if not entry.id then
    mod:warning("realms_loadout could not rebuild local weapon for slot %s", tostring(slot_name))

    return nil
  end

  return make_local_weapon_instance(entry, slot_name)
end

local function save_updated_weapon(profile, catalog, entry, updated_entry, updated_item)
  local items = table.shallow_copy(catalog.items)
  for i, existing in ipairs(items) do
    if existing == entry then items[i] = updated_entry; break end
  end
  local saved, reason = commit_items(profile, catalog, items)
  if not saved then return nil, reason end
  return updated_item
end

-- A source gear id identifies one RL-local weapon across every saved preset.
-- Preset override snapshots are only a fallback when its catalog entry is gone.
function WeaponCatalog.update_local_weapon(profile, source_gear_id, preview_item)
  if not profile or type(source_gear_id) ~= "string" or type(preview_item) ~= "table" then
    return nil, "invalid arguments"
  end

  local catalog = WeaponCatalog.ensure_catalog(profile)
  local entry = catalog and catalog.by_source and catalog.by_source[source_gear_id]

  if not entry or entry.removed or entry.unrestricted_human or not entry.id then
    return nil, "local weapon unavailable"
  end

  if preview_item.source_gear_id ~= source_gear_id or (preview_item.name or preview_item.id) ~= entry.id then
    return nil, "weapon identity changed"
  end

  local slot_name = first_forge_slot_name(entry.slots)
  local current = slot_name and make_local_weapon_instance(entry, slot_name)

  if not current then
    return nil, "weapon instance unavailable"
  end

  local current_stats = current.base_stats
  local requested_stats = preview_item.base_stats

  if type(current_stats) ~= "table" or type(requested_stats) ~= "table" or #current_stats ~= #requested_stats or #current_stats == 0 then
    return nil, "invalid base stats"
  end

  local stat_cap = mod:get("allow_uncapped_weapon_stats") and 1 or 0.8

  for i = 1, #current_stats do
    local previous = current_stats[i]
    local requested = requested_stats[i]
    local value = requested and tonumber(requested.value)

    if not previous or not requested or requested.name ~= previous.name or not value or value < 0 or value > 1 then
      return nil, "invalid base stats"
    end

    stat_cap = math.max(stat_cap, tonumber(previous.value) or 0)
  end

  local max_slots = mod:get("allow_uncapped_weapon_stats") and WeaponCatalog.MAX_MODIFIER_SLOTS or math.max(2, #(current.perks or {}), #(current.traits or {}))
  local perks = copy_selected_forge_slots(preview_item.perks)
  local traits = valid_forge_traits(preview_item.traits)

  if #perks > max_slots or #traits > max_slots or #perks ~= #(preview_item.perks or {}) or #traits ~= #(preview_item.traits or {}) then
    return nil, "invalid modifiers"
  end

  local base_stats = copy_forge_base_stats(requested_stats, stat_cap)
  local updated_entry = table.clone_instance(entry)
  local overrides = updated_entry.overrides or {}

  overrides.base_stats = base_stats
  local base_item_level, power = forge_weapon_levels(current.item_type, base_stats)
  overrides.baseItemLevel = base_item_level
  overrides.perks = perks
  overrides.traits = traits
  updated_entry.overrides = overrides
  updated_entry.baseItemLevel = overrides.baseItemLevel
  if entry.origin == "local" then
    overrides.itemLevel = power
    updated_entry.itemLevel = power
  end

  if type(updated_entry.__master_item) == "table" then
    updated_entry.__master_item.base_stats = table.clone_instance(base_stats)
    updated_entry.__master_item.baseItemLevel = overrides.baseItemLevel
    if entry.origin == "local" then updated_entry.__master_item.itemLevel = power end
    updated_entry.__master_item.perks = table.clone_instance(perks)
    updated_entry.__master_item.traits = table.clone_instance(traits)
  end

  local updated_item = make_local_weapon_instance(updated_entry, slot_name)

  if not updated_item then
    return nil, "failed to create weapon instance"
  end

  return save_updated_weapon(profile, catalog, entry, updated_entry, updated_item)
end

function WeaponCatalog.local_instances(profile, slot_name)
  local catalog = WeaponCatalog.ensure_catalog(profile)

  if not catalog then
    return {}
  end

  local items = {}

  for i = 1, #catalog.items do
    local entry = catalog.items[i]

    -- Forge template entries are never selectable equipment.
    if entry and entry.slots and entry.removed ~= true and entry.unrestricted_human ~= true then
      for ii = 1, #entry.slots do
        if entry.slots[ii] == slot_name then
          local instance = make_local_weapon_instance(entry, slot_name)

          if instance then
            items[#items + 1] = instance
          end

          break
        end
      end
    end
  end

  return items
end

function WeaponCatalog.add_forge_weapon(profile, preview_item, slot_name)
  if not profile or type(preview_item) ~= "table" then
    return nil, "invalid arguments"
  end

  local catalog = WeaponCatalog.ensure_catalog(profile)

  if not catalog then
    return nil, "weapon catalog unavailable"
  end

  local master_id = preview_item.name or preview_item.id

  if not master_id then
    return nil, "missing master id"
  end

  local master_item = MasterItems.get_item(master_id) or preview_item
  local master_copy = sanitize_value(master_item, {}, 0)

  if type(master_copy) ~= "table" then
    master_copy = sanitize_value(preview_item, {}, 0) or {}
  end

  local stat_cap = tonumber(preview_item.__forge_stat_cap) or 1
  local base_stats = copy_forge_base_stats(preview_item.base_stats, stat_cap)

  if #base_stats == 0 then
    base_stats = copy_forge_base_stats(master_copy.base_stats, stat_cap)
  end

  local base_item_level, power = forge_weapon_levels(master_copy.item_type or preview_item.item_type, base_stats)
  local perks = copy_selected_forge_slots(preview_item.perks)
  local traits = valid_forge_traits(preview_item.traits)
  local source_gear_id = new_forge_source_gear_id()

  slot_name = slot_name or first_forge_slot_name(preview_item.slots)

  if not slot_name then
    return nil, "unsupported weapon slot"
  end

  local overrides = {
    ver = 2,
    rarity = FORGE_OBTAIN_RARITY,
    characterLevel = FORGE_OBTAIN_CHARACTER_LEVEL,
    itemLevel = power,
    baseItemLevel = base_item_level,
    base_stats = base_stats,
    perks = perks,
    traits = traits,
  }

  local entry = {
    source_gear_id = source_gear_id,
    id = master_id,
    name = master_id,
    slots = { slot_name },
    origin = "local",
    rarity = FORGE_OBTAIN_RARITY,
    itemLevel = power,
    characterLevel = FORGE_OBTAIN_CHARACTER_LEVEL,
    baseItemLevel = base_item_level,
    overrides = overrides,
    __is_preview_item = false,
  }

  if not master_copy.weapon_template and preview_item.weapon_template then
    master_copy.weapon_template = preview_item.weapon_template
  end

  if not master_copy.item_type and preview_item.item_type then
    master_copy.item_type = preview_item.item_type
  end

  if master_copy.item_type then
    entry.item_type = master_copy.item_type
  end

  if master_copy.weapon_template then
    entry.weapon_template = master_copy.weapon_template
  end

  if master_copy.breeds then
    entry.breeds = table.clone_instance(master_copy.breeds)
  end

  if master_copy.archetypes then
    entry.archetypes = table.clone_instance(master_copy.archetypes)
  end

  master_copy.__forge_stat_cap = nil
  master_copy.rarity = FORGE_OBTAIN_RARITY
  master_copy.characterLevel = FORGE_OBTAIN_CHARACTER_LEVEL
  master_copy.itemLevel = power
  master_copy.baseItemLevel = base_item_level
  master_copy.base_stats = base_stats
  master_copy.perks = perks
  master_copy.traits = traits

  entry.__master_item = master_copy

  local instance = make_local_weapon_instance(entry, slot_name)

  if not instance then
    return nil, "failed to create weapon instance"
  end

  local items = table.shallow_copy(catalog.items)
  items[#items + 1] = entry
  local saved, reason = commit_items(profile, catalog, items)
  if not saved then return nil, reason end

  return instance
end

function WeaponCatalog.apply_local_weapon_mark(profile, original_item, mark_item)
  if not profile or type(original_item) ~= "table" or type(mark_item) ~= "table" then
    return nil, "invalid arguments"
  end

  local catalog = WeaponCatalog.ensure_catalog(profile)

  if not catalog then
    return nil, "weapon catalog unavailable"
  end

  local original = catalog.by_source[original_item.source_gear_id]
  local entry = original and table.shallow_copy(original)
  if not entry or not entry.id then
    return nil, "local catalog entry unavailable"
  end

  local mark_id = mark_item.name or mark_item.id

  if not mark_id then
    return nil, "missing weapon mark id"
  end

  local master_item = MasterItems.get_item(mark_id)

  if type(master_item) ~= "table" then
    return nil, "weapon mark master unavailable"
  end

  local master_copy = sanitize_value(master_item, {}, 0) or {}
  local stat_cap = tonumber(mark_item.__forge_stat_cap) or 1
  local base_stats = copy_forge_base_stats(mark_item.base_stats, stat_cap)

  if #base_stats == 0 then
    base_stats = copy_forge_base_stats(master_copy.base_stats, stat_cap)
  end

  local base_item_level, power = forge_weapon_levels(master_copy.item_type or mark_item.item_type, base_stats)
  local slot_name = first_forge_slot_name(entry.slots)

  if not slot_name then
    return nil, "unsupported weapon slot"
  end

  local mark_gear = mark_item.__gear or mark_item.gear
  local mark_master_data = mark_gear and mark_gear.masterDataInstance
  local mark_overrides = mark_master_data and mark_master_data.overrides or mark_item.overrides
  local overrides = sanitize_value(mark_overrides, {}, 0) or {}

  overrides.ver = overrides.ver or 2
  overrides.rarity = overrides.rarity or FORGE_OBTAIN_RARITY
  overrides.characterLevel = overrides.characterLevel or FORGE_OBTAIN_CHARACTER_LEVEL
  if entry.origin == "local" or overrides.itemLevel == nil then overrides.itemLevel = power end
  overrides.baseItemLevel = base_item_level
  overrides.base_stats = base_stats

  local current = make_local_weapon_instance(original, slot_name)
  if not current then return nil, "failed to create weapon instance" end
  local perks

  if type(current.perks) == "table" then
    perks = copy_selected_forge_slots(current.perks)
  else
    perks = copy_selected_forge_slots(mark_item.perks)

    if #perks == 0 then
      perks = copy_selected_forge_slots(overrides.perks)
    end
  end

  local traits

  if type(current.traits) == "table" then
    traits = copy_selected_forge_slots(current.traits)
  else
    traits = valid_forge_traits(mark_item.traits)

    if #traits == 0 then
      traits = valid_forge_traits(overrides.traits)
    end
  end

  overrides.perks = perks
  overrides.traits = traits

  entry.id = mark_id
  entry.name = mark_id
  entry.rarity = overrides.rarity
  entry.itemLevel = overrides.itemLevel
  entry.characterLevel = overrides.characterLevel
  entry.baseItemLevel = base_item_level
  entry.overrides = overrides

  if master_copy.item_type then
    entry.item_type = master_copy.item_type
  end

  if master_copy.weapon_template then
    entry.weapon_template = master_copy.weapon_template
  end

  if master_copy.breeds then
    entry.breeds = table.clone_instance(master_copy.breeds)
  end

  if master_copy.archetypes then
    entry.archetypes = table.clone_instance(master_copy.archetypes)
  end

  master_copy.__forge_stat_cap = nil
  master_copy.rarity = overrides.rarity
  master_copy.characterLevel = overrides.characterLevel
  master_copy.itemLevel = overrides.itemLevel
  master_copy.baseItemLevel = base_item_level
  master_copy.base_stats = base_stats
  master_copy.perks = perks
  master_copy.traits = traits

  entry.__master_item = master_copy

  local instance = make_local_weapon_instance(entry, slot_name)

  if not instance then
    return nil, "failed to create weapon instance"
  end

  return save_updated_weapon(profile, catalog, original, entry, instance)
end

function WeaponCatalog.apply_local_weapon_cosmetics(profile, weapon_item, selection)
  if not profile or not WeaponCatalog.is_local_weapon(weapon_item) then
    return nil, "invalid arguments"
  end

  local catalog = WeaponCatalog.ensure_catalog(profile)
  local entry = catalog and catalog.by_source and catalog.by_source[weapon_item.source_gear_id]
  if not entry or entry.removed or entry.origin == "external" then
    return nil, "local catalog entry unavailable"
  end

  if (weapon_item.name or weapon_item.id) ~= entry.id then
    return nil, "weapon identity changed"
  end

  local Items = require("scripts/utilities/items")
  if selection == nil then
    -- Older callers pass a preview with its appearance changes already applied.
    selection = {
      skin_name = weapon_item.overrides.slot_weapon_skin,
      trinket_name = Items.get_current_equipped_trinket(weapon_item),
    }
  end

  local slot_name = first_forge_slot_name(weapon_item.slots)
  if not slot_name then
    return nil, "unsupported weapon slot"
  end

  local updated_entry = table.shallow_copy(entry)
  updated_entry.overrides = table.clone_instance(entry.overrides or weapon_item.overrides or {})
  updated_entry.overrides.slot_weapon_skin = selection.skin_name
  local updated_item = make_local_weapon_instance(updated_entry, slot_name)
  if not updated_item then
    return nil, "failed to create weapon instance"
  end

  if selection.trinket_name or Items.get_current_equipped_trinket(updated_item) then
    -- The native helper restores default trinket nodes, then selects the active
    -- node for this skin. It only writes those nodes into the instance overrides.
    Items.add_weapon_trinket_on_preview_item(updated_item, selection.trinket_name, selection.skin_name)
    if Items.get_current_equipped_trinket(updated_item) ~= selection.trinket_name then
      return nil, "weapon trinket slot unavailable"
    end
    updated_entry.overrides.attachments = table.clone_instance(updated_item.overrides.attachments)
  end

  return save_updated_weapon(profile, catalog, entry, updated_entry, updated_item)
end

function WeaponCatalog.mark_local_weapons_removed(profile, source_gear_ids)
  if not source_gear_ids or #source_gear_ids == 0 then
    return false
  end

  local catalog = WeaponCatalog.ensure_catalog(profile)

  if not catalog or not catalog.by_source then
    return false
  end

  local selected = {}
  for _, source in ipairs(source_gear_ids) do
    if not catalog.by_source[source] then return false, "local weapon unavailable" end
    selected[source] = true
  end
  local items = {}
  for _, entry in ipairs(catalog.items) do
    if not selected[entry.source_gear_id] then
      items[#items + 1] = entry
    elseif entry.origin ~= "local" then
      local removed = table.shallow_copy(entry)
      removed.removed = true
      items[#items + 1] = removed
    end
  end
  return commit_items(profile, catalog, items)
end


function WeaponCatalog.is_local_weapon(item)
  return type(item) == "table" and item.__local_weapon == true or false
end

mod._module_WeaponCatalog = WeaponCatalog
return WeaponCatalog

