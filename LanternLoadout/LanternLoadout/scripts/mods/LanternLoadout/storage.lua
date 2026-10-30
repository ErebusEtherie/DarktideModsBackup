local mod = get_mod("LanternLoadout")
local M = {}
local io_api = Mods.lua.io
local os_api = Mods.lua.os or os
local function root()
    local appdata = os_api.getenv("APPDATA")
    assert(appdata, "APPDATA is unavailable; Windows is required for this release.")
    return appdata .. "\\Fatshark\\Darktide\\"
end
function M.read(path, limit)
    local f = io_api.open(path, "rb"); if not f then return nil end
    local data = f:read((limit or 4 * 1024 * 1024) + 1); f:close()
    assert(not data or #data <= (limit or 4 * 1024 * 1024), "File exceeds size limit.")
    return data
end
function M.write(path, data)
    local f, err = io_api.open(path, "wb"); assert(f, err)
    local result, write_err = f:write(data); local closed, close_err = f:close()
    assert(result and closed, write_err or close_err or "Failed to flush file.")
end
function M.snapshot(data)
    local id = tostring(data.character):gsub("[^%w%-]", "")
    local path = root() .. "LanternLoadout_snapshot_" .. id .. "_" .. tostring(os_api.time()) .. "_" .. tostring(math.random(100000, 999999)) .. ".json"
    local encoded = cjson.encode(data)
    M.write(path, encoded)
    assert(M.read(path) == encoded, "Snapshot verification failed; no changes made.")
    local index = mod:get("snapshot_index") or {}; index[id] = path
    mod:set("snapshot_index", index)
    -- An immediate pointer file supports recovery if the game crashes before DMF saves settings.
    M.write(root() .. "LanternLoadout_latest_" .. id .. ".txt", path)
    return path
end
function M.latest(character)
    local id = tostring(character):gsub("[^%w%-]", "")
    local path = M.read(root() .. "LanternLoadout_latest_" .. id .. ".txt", 2048)
    path = path or (mod:get("snapshot_index") or {})[id]
    assert(path and path:sub(1, #root()) == root() and path:match("LanternLoadout_snapshot_[%w%-_]+%.json$"), "No valid snapshot for this character.")
    local data = cjson.decode(assert(M.read(path), "Snapshot is missing."))
    assert(data.schema == 1 and data.character == character, "Snapshot character/schema mismatch.")
    return data, path
end
function M.journal(path, entries)
    M.write(path .. ".journal.json", cjson.encode(entries))
end
return M
