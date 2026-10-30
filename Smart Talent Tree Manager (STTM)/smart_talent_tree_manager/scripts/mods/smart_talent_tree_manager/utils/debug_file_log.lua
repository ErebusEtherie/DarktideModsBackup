local DebugFileLog = {}
local mod = get_mod("smart_talent_tree_manager")

-- Absolute, known path so the file is always created regardless of loader.
-- Use backslashes: the game's bundled Lua io.open does not accept forward
-- slashes on Windows.
local LOG_PATH = "K:\\SteamLibrary\\steamapps\\common\\Warhammer 40,000 DARKTIDE\\mods\\smart_talent_tree_manager\\sttm_debug.log"

-- DMF's mod:info runs string.format on the message, so any '%' throws
-- "invalid option". Escape '%' -> '%%' before logging to console.
local function _esc(s)
    return tostring(s):gsub("%%", "%%%%")
end

local _buf = {}
local _max = 300

local function _flush()
    if #_buf == 0 then return end
    pcall(function()
        local f = io.open(LOG_PATH, "a")
        if f then
            for _, l in ipairs(_buf) do f:write(l .. "\n") end
            f:close()
        end
    end)
    _buf = {}
end

local _last_msg = nil
local _last_time = 0
local _last_count = 0

-- Writes one deduplicated log line to the file and, when the mod setting
-- debug_enabled is on, mirrors it to the game console ONLY (never chat or
-- notifications). By default (debug_enabled off) the mod is fully silent and
-- everything lands in sttm_debug.log.
local function _emit(line, ts)
    pcall(function()
        local f = io.open(LOG_PATH, "a")
        if f then
            f:write(os.date("%H:%M:%S", ts) .. " " .. line .. "\n")
            f:close()
        end
    end)
    if mod and mod.info and mod.get and mod:get("debug_enabled") then
        pcall(function() mod:info("[STTM-DBG] " .. line) end)
    end
end

function DebugFileLog.write(msg)
    local s = _esc(msg)
    -- Identical consecutive messages within 0.5s are collapsed to a single
    -- line so per-frame/tooltip repeats do not thrash the log file.
    local now = os.time()
    if s == _last_msg and (now - _last_time) < 1 then
        _last_count = _last_count + 1
        return
    end
    if _last_msg and _last_count > 0 then
        _emit(_last_msg .. " (x" .. (_last_count + 1) .. ")", _last_time)
        _last_count = 0
    end
    _last_msg = s
    _last_time = now
    _emit(s, now)
end

function DebugFileLog.flush()
    _flush()
end

function DebugFileLog.reset()
    _buf = {}
    pcall(function()
        local f = io.open(LOG_PATH, "w")
        if f then f:close() end
    end)
end

return DebugFileLog
