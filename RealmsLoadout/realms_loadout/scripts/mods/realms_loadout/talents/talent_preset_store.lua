local Store = {}
local function copy(value) return type(value) == "table" and table.clone_instance(value) or nil end
local function shallow(source)
  local result = {}
  for key, value in pairs(source or {}) do result[key] = value end
  return result
end

function Store.resolve(mod, setting, character, snapshot, legacy, fallback, inherited, reconcile)
  local key = setting .. "_presets_v1"
  local saved = mod:get(key)
  local data = shallow(type(saved) == "table" and saved)
  local record = data[character]
  if reconcile and not record then return end
  local changed = false
  if record then
    record = shallow(record)
    record.slots = shallow(record.slots)
  else
    record = { slots = {}, active_key = snapshot.key,
      revision = math.max(tonumber(legacy and legacy.revision) or 0, inherited and inherited.revision or 0) }
    -- Prefer a slot's own imported tree over a character-wide legacy build.
    -- Subsequent edits belong only to their own loadout.
    for _, entry in ipairs(snapshot.entries) do
      record.slots[entry.key] = copy(inherited and inherited.slots[entry.key] or (not entry.seed_nodes and legacy) or fallback(entry))
    end
  end
  data[character] = record
  local active = snapshot.key
  for _, entry in ipairs(snapshot.entries) do
    if not record.slots[entry.key] then
      -- Migrate standalone native-slot builds by source id once. Imported slots
      -- otherwise retain their own official tree rather than the active tree.
      local native = not entry.seed_nodes and entry.source_id and record.slots["native:" .. tostring(entry.source_id)]
      record.slots[entry.key] = copy(inherited and inherited.slots[entry.key] or native
        or (entry.seed_nodes and fallback(entry)) or record.slots[record.active_key] or legacy or fallback(entry))
      changed = true
    end
  end
  if active and not record.slots[active] then
    record.slots[active] = copy(inherited and inherited.slots[active]
      or record.slots[record.active_key] or legacy or fallback())
    changed = true
  end
  if record.active_key ~= active then
    record.active_key = active
    record.revision = record.revision + 1
    changed = true
  end
  -- Remove trees belonging to deleted slots in this provider only. Temporarily
  -- disabling an equipment extension must preserve that provider's other data.
  if snapshot.namespace and (snapshot.authoritative or #snapshot.entries > 0) then
    local present = {}
    for _, entry in ipairs(snapshot.entries) do present[entry.key] = true end
    local prefix = snapshot.namespace .. ":"
    for slot in pairs(record.slots) do
      if slot:sub(1, #prefix) == prefix and not present[slot] then
        record.slots[slot], changed = nil, true
      end
    end
  end
  if changed and reconcile then
    mod:set(key, data)
    if mod.invalidate_custom_talent_build then mod.invalidate_custom_talent_build() end
  end
  return record, data, key
end

function Store.read(record, preset_key)
  local build = copy(record.slots[preset_key or record.active_key])
  if build then build.revision = record.revision end
  return build
end

function Store.write(mod, data, key, record, build, preset_key)
  local target = preset_key or record.active_key
  -- A delayed save from the outgoing editor cannot recreate a deleted slot.
  if not record.slots[target] then return nil end
  record.revision = record.revision + 1
  build.revision = record.revision
  record.slots[target] = copy(build)
  mod:set(key, data)
  if mod.invalidate_custom_talent_build then mod.invalidate_custom_talent_build() end
  return build
end

return Store
