local mod = get_mod("realms_loadout")
if mod._module_Storage then return mod._module_Storage end

local LocalFiles = mod:io_dofile("realms_loadout/scripts/mods/realms_loadout/local_files")

local ProfileUtils = require("scripts/utilities/profile_utils")
local CosmeticCatalog = mod:io_dofile("realms_loadout/scripts/mods/realms_loadout/cosmetic_catalog")
local WeaponCatalog = mod:io_dofile("realms_loadout/scripts/mods/realms_loadout/weapon_catalog")
local AttachmentCatalog = mod:io_dofile("realms_loadout/scripts/mods/realms_loadout/attachment_catalog")

local Storage = {}

function Storage.base_dir()
  return LocalFiles.base_dir()
end

local function clone_table(value)
  if type(value) ~= "table" then return value end
  return table.clone_instance(value)
end

local WEAPON_SLOTS = {
  slot_primary = true,
  slot_secondary = true,
}

local function is_weapon_slot(slot_name)
  return slot_name and WEAPON_SLOTS[slot_name] == true
end

local function local_item_catalog(item_data, slot_name)
  if item_data.local_attachment == true then return AttachmentCatalog, "local_attachment" end
  if item_data.local_weapon == true or is_weapon_slot(slot_name) then return WeaponCatalog, "local_weapon" end
  if CosmeticCatalog.supports_slot(slot_name) then return CosmeticCatalog, "local_cosmetic" end
end

local function rebuild_with_local_items(profile, items)
  local target = Storage.rebuild_profile(profile)
  target.loadout_item_data = target.loadout_item_data or {}
  target.loadout = target.loadout or {}
  target.visual_loadout = target.visual_loadout or {}
  for slot_name, row in pairs(profile.loadout_item_data) do
    if type(row) == "table" and row.local_item then
      target.loadout_item_data[slot_name] = clone_table(row)
      local item = items[slot_name]
      if item then
        target.loadout[slot_name] = item
        -- Native unpacking composes cosmetic children, hidden slots and hair masks.
        if not row.local_cosmetic then target.visual_loadout[slot_name] = item end
      end
    end
  end
  return target
end

local function rebuild_local_item_instances(profile)
  local items = {}
  for slot_name, item_data in pairs(profile.loadout_item_data or {}) do
    if type(item_data) == "table" and item_data.local_item then
      local catalog, marker = local_item_catalog(item_data, slot_name)
      local local_item = catalog and catalog.local_item_instance_from_data(profile, item_data, slot_name)
      if local_item then
        items[slot_name] = local_item
        item_data[marker] = true
        local gear_id = profile.loadout_item_ids[slot_name]
        if gear_id and local_item.gear_id ~= gear_id then
          rawset(local_item, "__gear_id", gear_id)
          rawset(local_item, "gear_id", gear_id)
        end
        local gear = local_item.__gear or local_item.gear
        if gear and gear.masterDataInstance then
          item_data.id = gear.masterDataInstance.id
          item_data.overrides = clone_table(gear.masterDataInstance.overrides)
        end
      end
    end
  end

  return rebuild_with_local_items(profile, items)
end

local function character_id(profile)
  local archetype = profile and profile.archetype

  return profile and profile.character_id
    or type(archetype) == "table" and archetype.name
    or archetype
    or "unknown"
end

local function loadouts_file_path(profile)
  return Storage.base_dir() .. "/loadouts_" .. character_id(profile) .. ".json"
end

local function archetype_name(profile)
  local archetype = profile and profile.archetype

  return type(archetype) == "table" and archetype.name or archetype
end

local function compact_profile(profile)
  return {
    content_requirements = clone_table(profile.content_requirements),
    loadout_item_ids = clone_table(profile.loadout_item_ids),
    loadout_item_data = clone_table(profile.loadout_item_data)

  }
end

function Storage.rebuild_profile(profile)
  local selected_nodes = clone_table(profile.selected_nodes)
  local talents = clone_table(profile.talents)
  local ok, rebuilt = pcall(function ()
    return ProfileUtils.unpack_profile(ProfileUtils.pack_profile(profile))
  end)

  if not ok or not rebuilt then
    return profile
  end

  -- ProfileUtils.unpack_profile may not rebuild the local selected_nodes
  -- / talents tables. They are opaque character data and
  -- must survive the pack/unpack roundtrip, otherwise switching a preset
  -- or applying equipment can clear the character’s equipped talents.
  rebuilt.selected_nodes = selected_nodes
  rebuilt.talents = talents

  return rebuilt
end

function Storage.resolve_loadout(character, saved, data, prepared, talents)
  if not saved or not saved.profile then return nil end

  data = data or Storage.loadouts_data(character)
  local compact = saved.profile
  -- These are identity fields consumed by native profile rendering and transport.
  local profile = prepared or {
    character_id = character.character_id, archetype = character.archetype,
    current_level = character.current_level, name = character.name, gender = character.gender,
    selected_voice = character.selected_voice, voice_effects = clone_table(character.voice_effects),
    character_height = character.character_height, lore = clone_table(character.lore),
    companion = clone_table(character.companion), narrative = clone_table(character.narrative),
    content_requirements = clone_table(compact.content_requirements),
    loadout_item_ids = clone_table(compact.loadout_item_ids) or {},
    loadout_item_data = clone_table(compact.loadout_item_data) or {},
    loadout = {}, visual_loadout = {},
  }
  local body = data.character_body
  if body and not prepared then
    for slot, id in pairs(body.loadout_item_ids or {}) do
      if profile.loadout_item_ids[slot] == nil then
        profile.loadout_item_ids[slot] = id
        profile.loadout_item_data[slot] = clone_table(body.loadout_item_data[slot])
      end
    end
  end

  profile.talent_points, profile.expertise_points = data.native_talent_points, data.native_expertise_points
  profile.selected_nodes, profile.talents = clone_table(saved.seed_nodes) or {}, {}
  if not talents and saved.id and mod.realms_loadout_capture_talent_intent then
    talents = mod.realms_loadout_capture_talent_intent(profile, saved.id, data)
  end
  if saved.id and mod.realms_loadout_preview_talents then mod.realms_loadout_preview_talents(profile, saved.id, talents) end
  return { profile = prepared or rebuild_local_item_instances(profile), talents = talents, preset_id = saved.id }
end

function Storage.profile_from_loadout(character, saved)
  local resolved = Storage.resolve_loadout(character, saved)
  return resolved and resolved.profile
end

-- Pick up external preset edits on the next workspace or equipment-page open.
function Storage.refresh_loadouts_cache()
  mod._loadouts_cache = nil
  mod._persisted_json = nil
  if mod.invalidate_custom_talent_build then mod.invalidate_custom_talent_build() end
end

local function copy_body_slots(body, compact)
  for _, field in ipairs({ "loadout_item_ids", "loadout_item_data" }) do
    for slot, value in pairs(compact[field] or {}) do
      if string.sub(slot, 1, 10) == "slot_body_" and body[field][slot] == nil then
        body[field][slot] = clone_table(value)
      end
    end
  end
end

function Storage.loadouts_data(profile)
  local path = loadouts_file_path(profile)
  mod._loadouts_cache = mod._loadouts_cache or {}
  local data = mod._loadouts_cache[path]
  if not data then
    data = LocalFiles.read_json(path)
    -- An existing file is authoritative, even when every slot was deleted.
    -- Older files had no import marker; do not repopulate or prune them.
    if data ~= nil then
      if type(data) ~= "table" or data.loadouts ~= nil and type(data.loadouts) ~= "table" then
        error("invalid saved RL loadouts in " .. path, 0)
      end
      data.presets_initialized = true
    end
  end

  if not data then
    data = {
      version = 2,
      presets_initialized = false,
      active_id = nil,
      loadouts = {}
    }
  end

  data.loadouts = data.loadouts or {}
  if not mod._loadouts_cache[path] then
    local active_id
    for _, saved in ipairs(data.loadouts) do
      if type(saved) ~= "table" or type(saved.id) ~= "string" then error("invalid RL preset in " .. path, 0) end
      if saved.id == data.active_id then active_id = saved.id end
    end
    data.active_id = active_id or data.loadouts[1] and data.loadouts[1].id
  end
  if data.presets_initialized and not data.character_body then
    local body = { loadout_item_ids = {}, loadout_item_data = {} }
    for _, saved in ipairs(data.loadouts) do copy_body_slots(body, saved.profile or {}) end
    data.character_body = body
  end

  mod._loadouts_cache[path] = data
  return data, path
end

function Storage.get_active_loadout(profile, data)
  data = data or Storage.loadouts_data(profile)
  local active_id = data.active_id

  for i = 1, #data.loadouts do
    if data.loadouts[i].id == active_id then
      return data.loadouts[i]
    end
  end

  return data.loadouts[1]
end

local function current_local_profile()
  local player = Managers.player and Managers.player:local_player_safe(1)

  return player and player:profile()
end

function Storage.get_profile_presets()
  local profile = current_local_profile()

  if not profile then
    return {}
  end

  return Storage.loadouts_data(profile).loadouts
end

function Storage.get_active_profile_preset_id()
  local profile = current_local_profile()

  if not profile then
    return nil
  end

  return Storage.loadouts_data(profile).active_id
end

function Storage.get_profile_preset(profile_preset_id)
  local loadouts = Storage.get_profile_presets()

  for i = 1, #loadouts do
    if loadouts[i].id == profile_preset_id then
      return loadouts[i]
    end
  end

  return nil
end

local function stage_loadouts(data)
  local staged = table.shallow_copy(data)
  staged.loadouts = table.shallow_copy(data.loadouts)
  return staged
end

local function commit_loadouts(profile, path, data, staged, slots_changed)
  local saved, reason, changed = LocalFiles.write_json(path, staged)
  if not saved then return false, reason end
  data.loadouts, data.active_id = staged.loadouts, staged.active_id
  if changed then
    if slots_changed and mod.realms_loadout_talent_presets_changed then
      mod.realms_loadout_talent_presets_changed(profile, data)
    end
    if mod.invalidate_custom_talent_build then mod.invalidate_custom_talent_build() end
  end
  return true
end

function Storage.save_active_profile_preset_id(profile_preset_id)
  local profile = current_local_profile()
  if not profile then return false, "no local player" end
  local data, path = Storage.loadouts_data(profile)
  if data.active_id == profile_preset_id then return true end
  if profile_preset_id and not Storage.get_profile_preset(profile_preset_id) then return false end
  local staged = table.shallow_copy(data)
  staged.active_id = profile_preset_id
  return commit_loadouts(profile, path, data, staged, true)
end

function Storage.add_profile_preset(profile, name, source_preset_id)
  if not profile then return nil end
  local data, path = Storage.loadouts_data(profile)
  if not data.presets_initialized then return nil end

  local staged = stage_loadouts(data)
  local id = "local-" .. tostring(os.time()) .. "-" .. tostring(math.random(100000, 999999))
  local captured = source_preset_id and mod.realms_loadout_capture_talent_intent(profile, source_preset_id, data)
  local nodes = captured and mod.realms_loadout_preset_seed(profile, source_preset_id, captured)
  staged.loadouts[#staged.loadouts + 1] = {
    id = id,
    name = name or mod:localize("loadout_default_name") .. " " .. tostring(#staged.loadouts + 1),
    seed_nodes = clone_table(nodes) or {},
    profile = compact_profile(profile),
  }
  local saved, reason = commit_loadouts(profile, path, data, staged, true)
  if not saved then
    mod:warning("Could not create RL preset: %s", tostring(reason))
    return nil
  end
  return id
end

function Storage.remove_profile_preset(profile_preset_id)
  local profile = current_local_profile()
  if not profile then return false end
  local data, path = Storage.loadouts_data(profile)
  for i, slot in ipairs(data.loadouts) do
    if slot.id == profile_preset_id then
      local staged = stage_loadouts(data)
      table.remove(staged.loadouts, i)
      if staged.active_id == profile_preset_id then
        local neighbor = staged.loadouts[math.max(i - 1, 1)]
        staged.active_id = neighbor and neighbor.id
      end
      return commit_loadouts(profile, path, data, staged, true)
    end
  end
  return false
end

local function change_preset_field(profile, data, path, id, field, value)
  for i, slot in ipairs(data.loadouts) do
    if slot.id == id then
      local staged = stage_loadouts(data)
      staged.loadouts[i] = table.shallow_copy(slot)
      staged.loadouts[i][field] = value
      local saved, reason = commit_loadouts(profile, path, data, staged)
      return saved, reason, staged.loadouts[i]
    end
  end
  return false, "no matching RL loadout"
end

function Storage.set_profile_preset_icon(id, icon_key)
  local profile = current_local_profile()
  if not profile then return false end
  local data, path = Storage.loadouts_data(profile)
  return change_preset_field(profile, data, path, id, "custom_icon_key", icon_key)
end

function Storage.move_active_loadout(forward)
  local profile = current_local_profile()
  if not profile then return false end
  local data, path = Storage.loadouts_data(profile)
  for i, slot in ipairs(data.loadouts) do
    if slot.id == data.active_id then
      local target = i + (forward and 1 or -1)
      if not data.loadouts[target] then return false end
      local staged = stage_loadouts(data)
      staged.loadouts[i], staged.loadouts[target] = staged.loadouts[target], staged.loadouts[i]
      return commit_loadouts(profile, path, data, staged)
    end
  end
  return false
end

local function seed_profile_presets(profile, inventory, character_data)
  local data, path = Storage.loadouts_data(profile)
  if data.presets_initialized then return true end
  local weapons, weapon_error = WeaponCatalog.sync_from_official(profile, inventory)
  if not weapons then return false, weapon_error end
  local attachments, attachment_error = AttachmentCatalog.sync_from_official(profile, inventory)
  if not attachments then return false, attachment_error end

  local body = { loadout_item_ids = {}, loadout_item_data = {} }
  copy_body_slots(body, profile)
  local saved = table.clone_instance(data)
  saved.native_talent_points = profile.talent_points
  saved.native_expertise_points = profile.expertise_points
  saved.character_body = body
  saved.owned_cosmetics = {}
  for _, item in pairs(inventory) do
    local slots = type(item.slots) == "string" and { item.slots } or item.slots or {}
    for _, slot in ipairs(slots) do
      if item.name and (CosmeticCatalog.supports_slot(slot) or slot == "slot_weapon_skin"
        or slot == "slot_trinket_1" or slot == "slot_trinket_2") then
        saved.owned_cosmetics[item.name] = true
        break
      end
    end
  end

  local function add_slot(preset, index)
    local compact = table.clone_instance(body)
    compact.content_requirements = clone_table(profile.content_requirements)
    local equipment = preset and (preset.loadout or {}) or profile.loadout_item_ids or {}
    for slot, gear_id in pairs(equipment) do
      local item = inventory[gear_id]
      local gear = item and (item.gear or item.__gear)
      local master = gear and gear.masterDataInstance
      local original = (profile.loadout_item_ids or {})[slot] == gear_id and (profile.loadout_item_data or {})[slot]
      local item_data = master and { id = master.id, overrides = clone_table(master.overrides) } or original and clone_table(original)
      local local_item
      if weapons.by_source[gear_id] and is_weapon_slot(slot) then
        item_data = item_data or { id = weapons.by_source[gear_id].id }
        item_data.source_gear_id, item_data.local_item, item_data.local_weapon = gear_id, true, true
        local_item = WeaponCatalog.make_local_weapon_instance(weapons.by_source[gear_id], slot)
      elseif attachments.by_source[gear_id] then
        item_data = item_data or { id = attachments.by_source[gear_id].id }
        item_data.source_gear_id, item_data.local_item, item_data.local_attachment = gear_id, true, true
        local_item = AttachmentCatalog.make_local_attachment_instance(attachments.by_source[gear_id])
      elseif item_data and CosmeticCatalog.supports_slot(slot) then
        local_item = CosmeticCatalog.local_item_instance_from_data(profile, item_data, slot)
        if local_item then item_data.local_item, item_data.local_cosmetic = true, true end
      end
      compact.loadout_item_ids[slot] = local_item and local_item.gear_id or gear_id
      compact.loadout_item_data[slot] = item_data or nil
    end
    local id = "local-" .. math.uuid()
    local names = preset and get_mod("LoadoutNames")
    saved.loadouts[#saved.loadouts + 1] = {
      id = id, source_preset_id = preset and preset.id, custom_icon_key = preset and preset.custom_icon_key,
      name = preset and ((names and names:get(preset.id)) or preset.name or string.format("%s %d", mod:localize("loadout_preset_name"), index))
        or mod:localize("loadout_default_name"),
      seed_nodes = clone_table(preset and (preset.talents or {}) or profile.selected_nodes or {}), profile = compact,
    }
    if preset and character_data.active_profile_preset_id == preset.id then saved.active_id = id end
  end

  for index, preset in ipairs(character_data.profile_presets or {}) do
    if preset.id then add_slot(preset, index) end
  end
  if #saved.loadouts == 0 then add_slot(nil, 1) end
  saved.active_id = saved.active_id or saved.loadouts[1].id
  saved.presets_initialized = true
  local written, reason = LocalFiles.write_new_json(path, saved)
  if written then
    mod._loadouts_cache[path] = saved
    if mod.realms_loadout_talent_presets_changed then mod.realms_loadout_talent_presets_changed(profile, saved) end
    if mod.invalidate_custom_talent_build then mod.invalidate_custom_talent_build() end
  end
  if not written then mod._loadouts_cache[path] = nil end
  return written, reason
end

local initializing = {}
function Storage.cancel_character_initialization()
  table.clear(initializing)
end

function Storage.initialize_character(player)
  local Promise = require("scripts/foundation/utilities/promise")
  local id = player:character_id()
  local ok, data = pcall(Storage.loadouts_data, { character_id = id })
  if not ok then return Promise.rejected(data) end
  if data.presets_initialized then return Promise.resolved() end
  local manager = Managers.connection
  local connection = manager and (manager._connection_host or manager._connection_client)
  local pending = initializing[id]
  if pending and pending.player == player and pending.connection == connection then return pending.promise end
  local entry = { player = player, connection = connection }
  initializing[id] = entry
  local function current()
    local connections = Managers.connection
    return mod:is_enabled() and initializing[id] == entry and player == Managers.player:local_player_safe(1)
      and not player.__deleted and player:character_id() == id
      and connection == (connections and (connections._connection_host or connections._connection_client))
  end
  local request = Promise.resolved():next(function()
    if not current() then error("character changed during RL initialization", 0) end
    return Storage.fetch_official_profile(player)
  end):next(function(profile)
    if not current() then error("character changed during RL initialization", 0) end
    return Managers.data_service.gear:fetch_inventory(id):next(function(items)
      if type(items) ~= "table" then error("inventory service returned no inventory", 0) end
      if not current() then error("character changed during RL initialization", 0) end
      local save = Managers.save
      if not save or not save._save_data or not save._save_data.save_loaded then error("character save is unavailable", 0) end
      if save:save_data_account_id() ~= player:account_id() then error("account changed during RL initialization", 0) end
      local accounts = save:data().account_data
      local account = accounts and accounts[player:account_id()]
      local character_data = account and account.character_data and account.character_data[id] or {}
      local ok, reason = seed_profile_presets(profile, items, character_data)
      if not ok then error(reason, 0) end
    end)
  end)
  entry.promise = request
  local function finished()
    if initializing[id] == entry then initializing[id] = nil end
  end
  request:next(finished, finished)
  return request
end

function Storage.load_working_profile(character)
  local resolved = Storage.resolve_active_loadout(character)
  return resolved and resolved.profile
end

function Storage.save_active_loadout(profile, context)
  local data, path = Storage.loadouts_data(profile)
  local active_id = context and context.preset_id or data.active_id
  local saved, reason, slot = change_preset_field(profile, data, path, active_id, "profile", compact_profile(profile))
  if not saved then return false, reason end
  if context and context.select_workspace == "realms" and active_id == data.active_id
    and type(mod.realms_loadout_submit_active) == "function" and Storage.realms_profile_changes_allowed() then
    context.resolved = Storage.resolve_loadout(profile, slot, data, profile)
    mod.realms_loadout_submit_active(context)
  end
  return true
end

function Storage.prepare_inventory_view_profile(view)
  local profile = view and view._presentation_profile

  if not profile then
    return nil, "inventory profile is unavailable"
  end

  local snapshot = table.clone_instance(profile)

  return Storage.build_profile_from_loadout_items(snapshot)
end

function Storage.save_inventory_view(view)
  local snapshot, prepare_error = Storage.prepare_inventory_view_profile(view)

  if not snapshot then
    mod:warning("realms_loadout auto-save failed: %s", tostring(prepare_error or "inventory profile is unavailable"))

    return false, prepare_error or "inventory profile is unavailable"
  end

  local preset_id = view._rl_preset_id
  if not preset_id then return false, "no active RL preset" end
  view._rl_pending_inventory_save = { profile = snapshot, preset_id = preset_id }
  local saved, save_error = Storage.save_active_loadout(snapshot, {
    source = "inventory_edit",
    select_workspace = "realms",
    preset_id = preset_id,
  })

  if saved then view._rl_pending_inventory_save = nil end

  if not saved then
    mod:warning("realms_loadout auto-save failed: %s", tostring(save_error or "unknown save error"))
  end

  return saved, save_error
end

function Storage.build_profile_from_loadout_items(profile)
  local loadout = profile.loadout or {}

  profile.loadout_item_ids = {}
  profile.loadout_item_data = {}

  for slot_name, item in pairs(loadout) do
    if item then
      local gear_id = item.gear_id or item.__gear_id or slot_name
      local master_item = item.__master_item
      local gear = item.__gear or item.gear
      local master_data = gear and gear.masterDataInstance
      local master_id = master_data and master_data.id or item.name or master_item and master_item.name
      local is_local_weapon = WeaponCatalog.is_local_weapon(item)
      local is_local_attachment = AttachmentCatalog.is_local_attachment(item)
      local is_local_cosmetic = CosmeticCatalog.is_local_item(item)
      local is_local_item = is_local_weapon or is_local_attachment or is_local_cosmetic
      local source_gear_id
      local overrides

      if master_data and master_data.overrides then
        overrides = table.clone_instance(master_data.overrides)
      elseif item.overrides then
        overrides = table.clone_instance(item.overrides)
      end

      if is_local_weapon then
        local catalog_entry = item.__weapon_catalog_entry

        source_gear_id = catalog_entry and catalog_entry.source_gear_id or item.source_gear_id
      elseif is_local_attachment then
        local catalog_entry = item.__attachment_catalog_entry

        source_gear_id = catalog_entry and catalog_entry.source_gear_id or item.source_gear_id
      end

      if not master_id then
        profile.loadout_item_ids[slot_name] = nil
        profile.loadout_item_data[slot_name] = nil
      else
        local item_data = {
          id = master_id,
          overrides = overrides
        }

        profile.loadout_item_ids[slot_name] = gear_id
        profile.loadout_item_data[slot_name] = item_data

        if is_local_item then
          item_data.local_item = true
        end

        if is_local_cosmetic then item_data.local_cosmetic = true end

        if is_local_weapon then
          item_data.local_weapon = true
          item_data.source_gear_id = source_gear_id
        end

        if is_local_attachment then
          item_data.local_attachment = true
          item_data.source_gear_id = source_gear_id
        end
      end
    end
  end

  profile.loadout_item_data.custom = true
  return rebuild_with_local_items(profile, loadout)
end

local function realms_session()
  local realms_mod = get_mod and get_mod("Realms")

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

function Storage.singleplayer_synchronizer()
  local connection = Managers.connection and Managers.connection._connection_host
  if not connection or connection.__class_name ~= "ConnectionSingleplayer" then return nil end
  local manager = Managers.profile_synchronization
  local sync = manager and manager:synchronizer_host()
  if sync == connection._profile_synchronizer_host then return sync end
end

function Storage.realms_profile_changes_allowed()
  local realms = get_mod and get_mod("Realms")
  if not realms or not realms:is_enabled() or not (is_realms_host() or is_realms_client()) then
    return Storage.singleplayer_synchronizer() ~= nil
  end

  local preparation = realms._preparation
  -- Keep the existing start guard frozen while its final snapshot is checked.
  if preparation and preparation.is_finalizing and preparation.is_finalizing() then return false end
  if preparation and preparation.allows_profile_changes and preparation.allows_profile_changes() then return true end

  -- Realms owns this policy, including the authoritative value on clients.
  -- Do not infer permission from a role, game state, or preparation phase name.
  local session = realms._session
  return type(session.loadout_changes_allowed) == "function" and session.loadout_changes_allowed() == true
end

function Storage.realms_workspace_available()
  -- Realms gates applying a profile, not editing a saved local loadout.
  return true
end

function Storage.active_workspace()
  return mod._realms_active_workspace
end

function Storage.realms_workspace_selected()
  return mod._realms_active_workspace == "realms"
end

function Storage.exit_and_apply_inventory_view(view)
  local pending = view and view._rl_pending_inventory_save
  if not pending then return true end
  -- Edits save at their action. Closing may retry that frozen failed write,
  -- never write a display/official profile into whichever slot is active now.
  local saved, save_error = Storage.save_active_loadout(pending.profile, { preset_id = pending.preset_id })

  if not saved then
    return false, save_error or "failed to save local loadout"
  end
  view._rl_pending_inventory_save = nil
  return true
end

local function tables_equal(left, right, seen)
  if left == right then
    return true
  end
  if type(left) ~= type(right) then
    return false
  end
  if type(left) ~= "table" then
    return false
  end

  seen = seen or {}
  if seen[left] == right then
    return true
  end
  seen[left] = right

  for key, value in pairs(left) do
    if not tables_equal(value, right[key], seen) then
      return false
    end
  end
  for key in pairs(right) do
    if left[key] == nil then
      return false
    end
  end

  return true
end

local function profiles_match(current, target, exact)
  if not current or not target or current.character_id ~= target.character_id then
    return false
  end
  if not tables_equal(current.loadout_item_ids or {}, target.loadout_item_ids or {})
    or not tables_equal(current.loadout_item_data or {}, target.loadout_item_data or {}) then
    return false
  end
  if not exact then
    return true
  end
  if not tables_equal(current.content_requirements or {}, target.content_requirements or {})
    or not tables_equal(current.selected_nodes or {}, target.selected_nodes or {})
    or not tables_equal(current.talents or {}, target.talents or {})
    or not tables_equal(current.talent_layout_selection or {}, target.talent_layout_selection or {})
    or not tables_equal(current.rl_stimm_native_points, target.rl_stimm_native_points)
    or current.talent_points ~= target.talent_points
    or current.expertise_points ~= target.expertise_points then
    return false
  end

  -- Client transitions carry a transport-only talent marker that is validated
  -- by the caller. It must not make otherwise identical profile data differ.
  return true
end
Storage.profiles_match = profiles_match

function Storage.fetch_official_profile(player)
  local Promise = require("scripts/foundation/utilities/promise")
  local characters = Managers.backend and Managers.backend.interfaces and Managers.backend.interfaces.characters
  if not characters or not player or player.__deleted then
    return Promise.rejected("official character service unavailable")
  end
  local character, account = player:character_id(), player:account_id()
  return characters:fetch_account_character(account, character, true, true):next(function(data)
    if not Managers.player or Managers.player:local_player_safe(1) ~= player or player.__deleted
      or player:character_id() ~= character or player:account_id() ~= account then
      return Promise.rejected("official character changed during request")
    end
    local profile = ProfileUtils.backend_profile_data_to_profile(ProfileUtils.process_backend_body(data))
    if not profile or profile.character_id ~= character then return Promise.rejected("invalid official character") end
    return profile
  end)
end

local function current_connection()
  local manager = Managers.connection
  return manager and (manager._connection_host or manager._connection_client)
end

function Storage.transaction_mode()
  if mod._realms_profile_writes_suspended then return nil, "workspace_transition" end
  return mod._realms_active_workspace == "realms" and "realms" or "official"
end

function Storage.commit_loadout_transaction(profile, mode, context)
  local current = Storage.transaction_mode()
  if not current or current ~= mode and not (mode == "realms" and context and context.select_workspace == "realms") then return false end
  if mode == "official" then return true end
  local player = Managers.player and Managers.player:local_player_safe(1)
  if not player or not Storage.profiles_match(player:profile(), profile, true) then return false end
  mod._realms_active_workspace = "realms"
  return true
end

local function native_handoff_current(request)
  local player = request.player
  return Storage.pending_official_open == request and not player.__deleted
    and Managers.player and Managers.player:local_player_safe(1) == player
    and player:character_id() == request.character and player:account_id() == request.account
    and current_connection() == request.connection and request.in_room == (is_realms_host() or is_realms_client())
end

local function is_rl_gear_id(id)
  return type(id) == "string" and id:find("realms_local_", 1, true) == 1
end

local function has_rl_items(profile)
  for _, id in pairs(profile.loadout_item_ids or {}) do
    if is_rl_gear_id(id) then return true end
  end
  for _, item in pairs(profile.loadout or {}) do
    local id = type(item) == "table" and item.gear_id or item
    if is_rl_gear_id(id) then return true end
  end
  return false
end

local talent_effects
local function has_rl_talents(profile)
  if not profile.tamm_custom_talents then return false end
  talent_effects = talent_effects or mod:io_dofile("realms_loadout/scripts/mods/realms_loadout/talents/talent_effects")
  return talent_effects.owns_profile(profile)
end

local function is_rl_profile(profile)
  return profile and (has_rl_talents(profile) or profile.rl_stimm_native_points ~= nil or has_rl_items(profile))
end

local function official_open_failed(request, reason)
  if Storage.pending_official_open == request then
    if request.in_room then
      request.failed = true
      request.read, request.target, request.open_native = nil, nil, nil
    else
      Storage.pending_official_open = nil
    end
    mod:warning("Could not open the official inventory: %s", tostring(reason))
  end
end

-- Realms can defer its character read behind an earlier native update. Only its
-- latest local notification owns the result prepared for this particular I press.
local expected_read, notifying
-- Native process_backend_body preserves the backend character table by reference.
Storage.official_read_owners = setmetatable({}, { __mode = "k" })

function Storage.official_notification(sync, peer, id)
  local request = Storage.pending_official_open or expected_read
  if not request or notifying or request.connection ~= current_connection() or request.player.__deleted
    or id ~= request.player:local_player_id() or (peer and peer ~= request.player:peer_id())
    or (sync and sync ~= request.connection:profile_synchronizer()) then return end
  expected_read = nil
  request.read, request.preparing, request.target = nil, nil, nil
  Storage.official_handoff_changed()
end

function Storage.official_read_expected()
  if expected_read and expected_read.connection ~= current_connection() then expected_read = nil end
  return expected_read ~= nil
end

function Storage.read_for_official_notification(func, characters, account, character, inventory, progression)
  local request = expected_read
  if not request or request.account ~= account or request.character ~= character or not inventory or not progression then
    return func(characters, account, character, inventory, progression)
  end
  expected_read = nil
  local Promise = require("scripts/foundation/utilities/promise")
  if not native_handoff_current(request) then return Promise.rejected("Official inventory request superseded") end
  local read = request.read or func(characters, account, character, inventory, progression)
  request.read = nil
  return read:next(function(body)
    if body and body.character then Storage.official_read_owners[body.character] = request end
    return body
  end)
end

function Storage.official_read_current(request)
  return native_handoff_current(request) and Storage.realms_profile_changes_allowed()
    and not mod.realms_loadout_has_custom_transaction()
end

function Storage.official_refresh_failed(reason)
  local request = Storage.pending_official_open
  if request and request.refresh_sent and not request.failed and native_handoff_current(request) then
    official_open_failed(request, reason)
  end
end

-- Return nil for the ordinary native path. A deferred open keeps the original
-- player, view and callbacks, including the game's own equip/save behavior.
function Storage.request_official_ui_open(player, open_native)
  local in_room = is_realms_host() or is_realms_client()
  local pending = Storage.pending_official_open
  local current = pending and native_handoff_current(pending)
  local retry = current and pending.failed
  if current and not retry then
    pending.open_native = open_native
    Storage.official_handoff_changed()
    return true
  end
  Storage.pending_official_open = nil
  local takeover = mod._rl_takeover
  local owns_profile = takeover and takeover.player == player and takeover.connection == current_connection()
    and takeover.character == player:character_id() and takeover.account == player:account_id()
  if not retry and not owns_profile and not is_rl_profile(player:profile()) and not (in_room and
    (Storage.realms_workspace_selected() or mod.realms_loadout_has_custom_transaction())) then
    return nil
  end
  if in_room and not Storage.realms_profile_changes_allowed() then return false end

  local request = { player = player, character = player:character_id(), account = player:account_id(),
    connection = current_connection(), open_native = open_native, in_room = in_room }
  Storage.pending_official_open = request
  mod._realms_active_workspace = nil
  if in_room then
    if not retry then mod.realms_loadout_pause_transaction() end
    local characters = Managers.backend and Managers.backend.interfaces and Managers.backend.interfaces.characters
    if characters then
      request.preparing = true
      request.read = characters:fetch_account_character(request.account, request.character, true, true)
      request.read:next(function()
        if not request.preparing or not native_handoff_current(request) then return end
        request.preparing = nil
        Storage.official_handoff_changed()
      end, function(reason)
        if request.preparing then official_open_failed(request, reason) end
      end)
    else
      official_open_failed(request, "official character service unavailable")
    end
    Storage.official_handoff_changed()
  else
    Storage.fetch_official_profile(player):next(function(profile)
      if not native_handoff_current(request) then return end
      local sync = Storage.singleplayer_synchronizer()
      if sync then
        request.previous_live = player:profile()
        request.target = ProfileUtils.unpack_profile(ProfileUtils.pack_profile(profile))
        sync:override_singleplay_profile(player:peer_id(), player:local_player_id(), profile)
        Storage.official_handoff_changed()
        return
      end
      -- A player can retain the last Realms equipment after the room connection is gone.
      Storage.pending_official_open = nil
      if is_rl_profile(player:profile()) then player:set_profile(profile) end
      request.open_native()
    end):catch(function(reason) official_open_failed(request, reason) end)
  end
  return true
end

local function notify_native_profile_change(player, connection)
  if is_realms_host() then
    connection:profile_synchronizer():profile_changed(player:peer_id(), player:local_player_id())
  else
    Managers.connection:send_rpc_server("rpc_notify_profile_changed", player:local_player_id())
  end
end

local function complete_official_open(request)
  if not native_handoff_current(request) then
    Storage.pending_official_open = nil
    return
  end
  if not request.in_room then
    if not request.target then return end
  elseif not Storage.realms_profile_changes_allowed() or mod.realms_loadout_has_custom_transaction() then
    Storage.pending_official_open = nil
    return
  else
    local status = mod.realms_loadout_transaction_status()
    if status == "rejected" or status == "unsupported" then
      Storage.pending_official_open = nil
      return
    end
    if status ~= "committed" or request.preparing or request.failed then return end
  end
  if request.in_room and not request.refresh_sent then
    request.refresh_sent = true
    request.previous_live = request.player:profile()
    expected_read, notifying = request, request
    local ok, reason = pcall(notify_native_profile_change, request.player, request.connection)
    notifying = nil
    if not ok then
      expected_read = nil
      official_open_failed(request, reason)
    end
    return
  end
  local current = request.player:profile()
  if not request.target or not current or current == request.previous_live or has_rl_talents(current)
    or not Storage.profiles_match(current, request.target, true) then return end
  Storage.pending_official_open = nil
  mod._rl_takeover = nil
  -- Native inventory validates the materialized items, not just their packed fields.
  if has_rl_items(current) then request.player:set_profile(request.target) end
  request.open_native()
end

-- The native synchronizer emits its completion event before removing the queue entry.
-- Coalesce callbacks for this request and finish outside that native call stack.
function Storage.official_handoff_changed()
  local request = Storage.pending_official_open
  if not request or request.scheduled then return end
  request.scheduled = true
  local Promise = require("scripts/foundation/utilities/promise")
  Promise.resolved():next(function()
    request.scheduled = nil
    if Storage.pending_official_open == request then complete_official_open(request) end
  end)
end

function Storage.observe_official_profile(profile)
  if not profile or not (is_realms_client() or is_realms_host()) then return end
  local request = Storage.pending_official_open
  if request and request.refresh_sent and native_handoff_current(request) and profile.character_id == request.character then
    -- The synchronizer packs and unpacks this exact backend result on both host and guest.
    request.target = ProfileUtils.unpack_profile(ProfileUtils.pack_profile(profile))
    Storage.official_handoff_changed()
  end
end

-- Retain the submitted builds until pending room replication has retired.
function Storage.begin_realms_takeover(player, target)
  local old = mod._rl_takeover
  if old and old.player == player and old.connection == current_connection()
    and old.character == player:character_id() and old.account == player:account_id() then
    old.previous, old.target = old.target, target
    return
  end
  local identity = mod:persistent_table("official_player_restore")
  if identity.guard then identity.guard:stop() end
  identity.serial = (identity.serial or 0) + 1
  mod._rl_takeover = { player = player, character = player:character_id(), account = player:account_id(),
    connection = current_connection(), target = target }
end

function Storage.clear_realms_profile_state(restore)
  Storage.pending_official_open = nil
  local takeover = mod._rl_takeover
  mod._rl_takeover, mod._realms_active_workspace = nil, nil
  if not restore or not takeover then return end
  local player, connection = takeover.player, current_connection()
  if connection and connection ~= takeover.connection then return end
  local identity = mod:persistent_table("official_player_restore")
  identity.serial = (identity.serial or 0) + 1
  local serial = identity.serial
  local function same_player()
    return identity.serial == serial and not mod._rl_takeover and Managers.player
      and Managers.player:local_player_safe(1) == player and not player.__deleted
      and player:character_id() == takeover.character and player:account_id() == takeover.account
      and current_connection() == connection
  end
  if not same_player() then return end
  local hooks = mod._realms_profile_hooks
  if hooks and hooks.cancel_owned_updates then hooks.cancel_owned_updates(nil, "restore official player") end
  local function retired(profile)
    return Storage.profiles_match(profile, takeover.target, true) or Storage.profiles_match(profile, takeover.previous, true)
  end
  local live = player:profile()
  local guard
  -- A guest may still receive its last RL build while native replication catches up.
  if connection and connection == takeover.connection and is_realms_client() and Managers.event then
    local events = Managers.event
    guard = {}
    if not retired(live) then guard.official = live end
    function guard:stop()
      events:unregister(self, "event_player_set_profile")
      events:unregister(self, "player_removed")
      identity.guard = nil
    end
    function guard:removed(removed)
      if removed == player then self:stop() end
    end
    function guard:updated(changed, profile)
      if changed ~= player then return end
      if not same_player() then self:stop() return end
      if profile == self.official then return end
      if retired(profile) then
        if self.official then player:set_profile(self.official) end
      else
        identity.serial = identity.serial + 1
        self:stop()
      end
    end
    identity.guard = guard
    events:register(guard, "event_player_set_profile", "updated", "player_removed", "removed")
  end
  if not retired(live) then return end
  Storage.fetch_official_profile(player):next(function(profile)
    if not same_player() or not retired(player:profile()) then return end
    if guard then guard.official = profile end
    local sync = Storage.singleplayer_synchronizer()
    if sync then
      sync:override_singleplay_profile(player:peer_id(), player:local_player_id(), profile)
      return
    end
    player:set_profile(profile)
    if connection and connection == takeover.connection and (is_realms_host() or is_realms_client())
      and Storage.realms_profile_changes_allowed() then
      notify_native_profile_change(player, connection)
    end
  end):catch(function(reason)
    if same_player() then mod:warning("Could not refresh the restored official character: %s", tostring(reason)) end
  end)
end

function Storage.resolve_active_loadout(character, data, talents)
  data = data or Storage.loadouts_data(character)
  local saved = Storage.get_active_loadout(character, data)
  return Storage.resolve_loadout(character, saved or { profile = {} }, data, nil, talents)
end

function Storage.apply_active_on_host(context)
  if not Storage.realms_profile_changes_allowed() then return false, "profile_changes_disallowed" end
  return mod.realms_loadout_submit_active(context)
end

function Storage.mark_realms_workspace_entered(view)
  local player = Managers.player and Managers.player:local_player_safe(1)

  if not player or player.__deleted or not view or view._preview_player ~= player
    or view._character and view._character ~= player:character_id()
  then
    return false, "Realms workspace belongs to a different player"
  end

  local connection = Managers.connection and (Managers.connection._connection_host or Managers.connection._connection_client)
  if view._connection and view._connection ~= connection then
    return false, "Realms workspace belongs to a different connection"
  end
  Storage.pending_official_open = nil
  if view._realms_entry_submitted then return true end
  view._realms_entry_submitted = true

  local resolved = Storage.resolve_active_loadout(player:profile())
  if not resolved then return false, "RL profile unavailable" end
  view._rl_entry_loadout = resolved
  if resolved.preset_id and Storage.realms_profile_changes_allowed() then
    local accepted, reason = Storage.apply_active_on_host({ source = "workspace_open", select_workspace = "realms", resolved = resolved })
    if not accepted then mod:warning("Could not submit the active RL loadout on workspace entry: %s", tostring(reason)) end
  end
  return true
end

mod._module_Storage = Storage
return Storage

