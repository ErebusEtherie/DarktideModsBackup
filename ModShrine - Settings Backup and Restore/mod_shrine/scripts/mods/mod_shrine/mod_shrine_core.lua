-- ModShrine v0.5.6 architecture refactor: shared core utilities.
--
-- This module intentionally contains only behavior that was previously local to
-- mod_shrine.lua. It is loaded through DMF's io_dofile path so the public
-- protection engine can keep the same runtime semantics while freeing top-level
-- locals in the main Darktide Lua chunk.

local mod = get_mod("mod_shrine")
local dmf = get_mod("DMF")
local _io = Mods.lua.io
local _os = Mods.lua.os

local HASH_MODULUS = 4294967296
local ensured_dirs = {}
local dmf_flush_warned = false

local function q(path)
    return '"' .. tostring(path):gsub('"', '""') .. '"'
end

local function trim(value)
    value = tostring(value or "")
    value = value:gsub("^%s+", "")
    value = value:gsub("%s+$", "")
    return value
end

local function lower(value)
    return string.lower(tostring(value or ""))
end

local function env(name)
    if not _os or not _os.getenv then
        return nil
    end
    return _os.getenv(name)
end

local function notify(text)
    if mod:get("show_notifications") ~= false then
        mod:notify(text)
    end
end

local function wall_now()
    return Application.time_since_launch()
end

local function perf_now()
    if _os and _os.clock then
        return _os.clock()
    end

    if os and os.clock then
        return os.clock()
    end

    return Application.time_since_launch()
end

local function perf_ms(started_at)
    return math.max((perf_now() - (started_at or perf_now())) * 1000, 0)
end

local function perf_log(label, started_at, extra)
    local elapsed = perf_ms(started_at)
    local suffix = extra and (" | " .. tostring(extra)) or ""

    mod:info("[ModShrine][PERF] %s=%.2fms%s", tostring(label), elapsed, suffix)

    if elapsed >= (mod._perf_slow_phase_ms or 50) then
        mod:info(
            "[ModShrine][PERF] SLOW_PHASE label=%s elapsed=%.2fms threshold=%.2fms%s",
            tostring(label),
            elapsed,
            tonumber(mod._perf_slow_phase_ms) or 50,
            suffix
        )
    end

    return elapsed
end

local function perf_track(job, label, started_at, extra)
    local elapsed = perf_log(label, started_at, extra)

    if job then
        job.work_sum_ms = (job.work_sum_ms or 0) + elapsed
        job.max_phase_ms = math.max(job.max_phase_ms or 0, elapsed)
    end

    return elapsed
end


local function stable_setting_value(value, seen)
    local value_type = type(value)

    if value_type == "nil" then
        return "nil"
    elseif value_type == "boolean" then
        return value and "true" or "false"
    elseif value_type == "number" then
        return string.format("%.17g", value)
    elseif value_type == "string" then
        return string.format("%q", value)
    elseif value_type ~= "table" then
        return "<" .. value_type .. ":" .. tostring(value) .. ">"
    end

    seen = seen or {}
    if seen[value] then
        return "<cycle>"
    end
    seen[value] = true

    local keys = {}
    for key in pairs(value) do
        keys[#keys + 1] = key
    end

    table.sort(keys, function(a, b)
        local ta, tb = type(a), type(b)
        if ta == tb then
            return tostring(a) < tostring(b)
        end
        return ta < tb
    end)

    local parts = {}
    for _, key in ipairs(keys) do
        parts[#parts + 1] =
            "[" .. stable_setting_value(key, seen) .. "]=" ..
            stable_setting_value(value[key], seen)
    end

    seen[value] = nil
    return "{" .. table.concat(parts, ",") .. "}"
end

local function force_dmf_settings_flush(reason)
    if not dmf or type(dmf.save_unsaved_settings_to_file) ~= "function" then
        if not dmf_flush_warned then
            dmf_flush_warned = true
            mod:warning(
                "[ModShrine] DMF save_unsaved_settings_to_file() is unavailable; live-flush protection disabled."
            )
        end
        return false
    end

    local started = perf_now()
    local ok, err = pcall(dmf.save_unsaved_settings_to_file)

    if not ok then
        mod:error(
            "[ModShrine] DMF live settings flush failed (%s): %s",
            tostring(reason or "unknown"),
            tostring(err)
        )
        return false
    end

    perf_log("dmf_settings_flush", started, tostring(reason or "unknown"))
    return true
end

local function hash_string(data)
    if data == nil then
        return nil
    end

    local hash = 5381
    data = tostring(data)

    for i = 1, #data do
        hash = (hash * 33 + string.byte(data, i)) % HASH_MODULUS
    end

    return string.format("%08x", hash)
end

local function file_size(path)
    if not _io or not _io.open or not path then
        return nil
    end

    local file = _io.open(path, "rb")
    if not file then
        return nil
    end

    local size = file:seek("end")
    file:close()
    return size
end

local function file_exists(path)
    return file_size(path) ~= nil
end

local function read_all(path)
    if not _io or not _io.open or not path then
        return nil
    end

    local file = _io.open(path, "rb")
    if not file then
        return nil
    end

    local data = file:read("*a")
    file:close()
    return data
end

local function write_all(path, data)
    if not _io or not _io.open or not path then
        return false
    end

    local file = _io.open(path, "wb")
    if not file then
        return false
    end

    file:write(data or "")
    file:close()
    return true
end

local function content_hash(path)
    local data = read_all(path)
    return data and hash_string(data) or nil
end

local function stamp()
    if _os and _os.date then
        return _os.date("%Y%m%d_%H%M%S")
    end

    return tostring(math.floor(Application.time_since_launch()))
end

local function vault_root()
    local localappdata = env("LOCALAPPDATA") or env("LocalAppData")
    if not localappdata then
        return nil
    end

    return localappdata .. "\\ModShrine\\Darktide"
end

local function snapshots_path()
    local root = vault_root()
    return root and (root .. "\\snapshots") or nil
end

local function known_good_path()
    local root = vault_root()
    return root and (root .. "\\known_good") or nil
end

local function persistent_archive_path()
    local root = vault_root()
    return root and (root .. "\\mod_archive") or nil
end

local function exports_path()
    local root = vault_root()
    return root and (root .. "\\exports") or nil
end

local function restore_staging_path()
    local root = vault_root()
    return root and (root .. "\\restore_staging") or nil
end

local function restore_pending_path()
    local root = vault_root()
    return root and (root .. "\\RESTORE_PENDING.txt") or nil
end

local function restore_result_path()
    local root = vault_root()
    return root and (root .. "\\RESTORE_RESULT.txt") or nil
end

local function restore_cancel_path()
    local root = vault_root()
    return root and (root .. "\\RESTORE_CANCEL.txt") or nil
end

local function restore_watcher_path()
    local root = vault_root()
    return root and (root .. "\\apply_pending_restore.cmd") or nil
end

local function restore_launcher_path()
    local root = vault_root()
    return root and (root .. "\\apply_pending_restore_hidden.vbs") or nil
end

local function pre_restore_metadata_path()
    local root = vault_root()
    return root and (root .. "\\PRE_RESTORE_LATEST.txt") or nil
end

local function latest_metadata_path()
    local root = vault_root()
    return root and (root .. "\\LATEST.txt") or nil
end

local function auto_index_path()
    local root = vault_root()
    return root and (root .. "\\AUTO_SNAPSHOTS.txt") or nil
end

local function known_good_metadata_path()
    local root = vault_root()
    return root and (root .. "\\KNOWN_GOOD.txt") or nil
end

local function retired_mods_path()
    local root = vault_root()
    return root and (root .. "\\RETIRED_MODS.txt") or nil
end


local function seen_mods_path()
    local root = vault_root()
    return root and (root .. "\\SEEN_MODS.txt") or nil
end

local function missing_alert_path()
    local root = vault_root()
    return root and (root .. "\\LAST_MISSING_ALERT.txt") or nil
end

local function directory_exists_fast(path)
    if not path or not _os or type(_os.rename) ~= "function" then
        return false
    end

    local ok, result = pcall(_os.rename, path, path)
    return ok and result ~= nil and result ~= false
end

local function ensure_dir(path)
    if not path then
        return false
    end

    if ensured_dirs[path] then
        return true
    end

    -- os.rename(path, path) is a cheap in-process existence test for existing
    -- directories on the supported Windows runtime. This avoids spawning a
    -- command shell for every already-existing vault folder on the first backup.
    if directory_exists_fast(path) then
        ensured_dirs[path] = true
        return true
    end

    if not _os or not _os.execute then
        return false
    end

    _os.execute('if not exist ' .. q(path) .. ' mkdir ' .. q(path) .. ' > nul 2>&1')
    ensured_dirs[path] = true
    return true
end

local function source_path()
    local appdata = env("APPDATA") or env("AppData")
    if not appdata then
        return nil
    end

    local candidates = {
        appdata .. "\\Fatshark\\Darktide\\user_settings.config",
        appdata .. "\\Fatshark\\MicrosoftStore\\Darktide\\user_settings.config",
    }

    for _, candidate in ipairs(candidates) do
        if file_exists(candidate) then
            return candidate
        end
    end

    return nil
end

local function find_load_order_path()
    local candidates = {
        "..\\mods\\mod_load_order.txt",
        ".\\..\\mods\\mod_load_order.txt",
    }

    for _, candidate in ipairs(candidates) do
        if file_exists(candidate) then
            return candidate, candidate:gsub("\\mod_load_order%.txt$", "")
        end
    end

    return nil, nil
end

local function sanitize_file_component(name)
    local clean = tostring(name or "unknown")
    clean = clean:gsub('[<>:"/\\|%?%*]', "_")
    clean = clean:gsub("[%c]", "_")
    clean = clean:gsub("%s+", "_")
    clean = clean:gsub("_+", "_")
    clean = clean:gsub("^_+", ""):gsub("_+$", "")

    if clean == "" then
        clean = "unnamed"
    end

    if #clean > 72 then
        clean = clean:sub(1, 72)
    end

    return clean
end

local function sorted_names_from_map(map)
    local names = {}

    for _, value in pairs(map or {}) do
        names[#names + 1] = value
    end

    table.sort(names, function(a, b)
        return lower(a) < lower(b)
    end)

    return names
end

local function map_count(map)
    local count = 0
    for _ in pairs(map or {}) do
        count = count + 1
    end
    return count
end

local function names_to_map(names)
    local map = {}

    for _, name in ipairs(names or {}) do
        name = trim(name)
        if name ~= "" then
            map[lower(name)] = name
        end
    end

    return map
end

local function map_union_into(target, source)
    for key, name in pairs(source or {}) do
        if not target[key] then
            target[key] = name
        end
    end
end

local function map_difference(left, right)
    local result = {}

    for key, name in pairs(left or {}) do
        if not right or not right[key] then
            result[key] = name
        end
    end

    return result
end

local function map_intersection(left, right)
    local result = {}

    for key, name in pairs(left or {}) do
        if right and right[key] then
            result[key] = name
        end
    end

    return result
end

local function map_excluding(source, exclusions)
    local result = {}

    for key, name in pairs(source or {}) do
        if not exclusions or not exclusions[key] then
            result[key] = name
        end
    end

    return result
end

local function read_name_map(path)
    local data = read_all(path)
    if not data then
        return {}
    end

    local names = {}

    for line in string.gmatch(data, "[^\r\n]+") do
        line = trim(line)
        if line ~= "" and not line:match("^#") then
            names[#names + 1] = line
        end
    end

    return names_to_map(names)
end

local function write_name_map(path, map)
    local names = sorted_names_from_map(map)
    return write_all(path, table.concat(names, "\n") .. (#names > 0 and "\n" or ""))
end

local function read_enabled_mods()
    local load_order_path = find_load_order_path()
    if not load_order_path then
        return {}, false
    end

    local data = read_all(load_order_path)
    if not data then
        return {}, false
    end

    local names = {}

    for line in string.gmatch(data, "[^\r\n]+") do
        line = trim(line)

        if line ~= ""
            and not line:match("^%-%-")
            and not line:match("^#")
        then
            names[#names + 1] = line
        end
    end

    return names_to_map(names), true
end

return {
    q = q,
    trim = trim,
    lower = lower,
    env = env,
    notify = notify,
    wall_now = wall_now,
    perf_now = perf_now,
    perf_ms = perf_ms,
    perf_log = perf_log,
    perf_track = perf_track,
    stable_setting_value = stable_setting_value,
    force_dmf_settings_flush = force_dmf_settings_flush,
    hash_string = hash_string,
    file_size = file_size,
    file_exists = file_exists,
    read_all = read_all,
    write_all = write_all,
    content_hash = content_hash,
    stamp = stamp,
    vault_root = vault_root,
    snapshots_path = snapshots_path,
    known_good_path = known_good_path,
    persistent_archive_path = persistent_archive_path,
    exports_path = exports_path,
    restore_staging_path = restore_staging_path,
    restore_pending_path = restore_pending_path,
    restore_result_path = restore_result_path,
    restore_cancel_path = restore_cancel_path,
    restore_watcher_path = restore_watcher_path,
    restore_launcher_path = restore_launcher_path,
    pre_restore_metadata_path = pre_restore_metadata_path,
    latest_metadata_path = latest_metadata_path,
    auto_index_path = auto_index_path,
    known_good_metadata_path = known_good_metadata_path,
    retired_mods_path = retired_mods_path,
    seen_mods_path = seen_mods_path,
    missing_alert_path = missing_alert_path,
    directory_exists_fast = directory_exists_fast,
    ensure_dir = ensure_dir,
    source_path = source_path,
    find_load_order_path = find_load_order_path,
    sanitize_file_component = sanitize_file_component,
    sorted_names_from_map = sorted_names_from_map,
    map_count = map_count,
    names_to_map = names_to_map,
    map_union_into = map_union_into,
    map_difference = map_difference,
    map_intersection = map_intersection,
    map_excluding = map_excluding,
    read_name_map = read_name_map,
    write_name_map = write_name_map,
    read_enabled_mods = read_enabled_mods,
}
