local mod = get_mod("realms_loadout")
if mod._workspace_presets then return mod._workspace_presets end
local Storage = mod:io_dofile("realms_loadout/scripts/mods/realms_loadout/storage")
local Presets = {}
mod._workspace_presets = Presets
function Presets.native_points(character_id)
  local ok, data = pcall(Storage.loadouts_data, { character_id = character_id })
  if not ok then return nil end
  return data.native_talent_points, data.native_expertise_points
end

function Presets.snapshot(profile, data)
  local player = Managers.player and Managers.player:local_player_safe(1)
  if not player or player.__deleted or not profile or player:character_id() ~= profile.character_id then
    return { entries = {} }
  end
  if not data then
    local ok, saved = pcall(Storage.loadouts_data, profile)
    if not ok then return { entries = {} } end
    data = saved
  end
  local snapshot = { namespace = "local_equipment", entries = {}, authoritative = data.presets_initialized,
    native_talent_points = data.native_talent_points, native_expertise_points = data.native_expertise_points }
  for _, slot in ipairs(data.loadouts) do
    local key = "local_equipment:" .. tostring(slot.id)
    snapshot.entries[#snapshot.entries + 1] = { key = key, id = slot.id, source_id = slot.source_preset_id, seed_nodes = slot.seed_nodes }
    if slot.id == data.active_id then snapshot.key = key end
  end
  -- Storage.get_active_loadout uses the first saved slot for legacy or stale active IDs.
  if not snapshot.key and snapshot.entries[1] then snapshot.key = snapshot.entries[1].key end
  return snapshot, data
end
return Presets
