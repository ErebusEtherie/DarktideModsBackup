local mod = get_mod("LoadoutAnalyzer")

-- Darktide's mod sandbox has no `io`/`os` globals, but the mod loader keeps the real libraries.
-- Outside the game (e.g. the tests), fall back to the plain globals. rawget, because a missing
-- global can be an error.
local loader = rawget(_G, "Mods")
local raw_io, raw_os
if loader then
    local DMF = get_mod("DMF")
    raw_io = DMF:persistent_table("_loadout_analyzer_io")
    if not raw_io.initialized then
        raw_io = DMF.deepcopy(loader.lua.io)
        raw_io.initialized = true
    end
    raw_os = DMF:persistent_table("_loadout_analyzer_os")
    if not raw_os.initialized then
        raw_os = DMF.deepcopy(loader.lua.os)
        raw_os.initialized = true
    end
else
    raw_io, raw_os = io, os
end

mod.raw_io, mod.raw_os = raw_io, raw_os
mod.raw_ffi = loader and loader.lua.ffi

function mod.log_encode_value(v)
    local t = type(v)
    if t == "number" then
        if v ~= v or v == math.huge or v == -math.huge then return "null" end
        -- Enough digits that a big total reads back the same.
        return string.format("%.10g", v)
    elseif t == "string" then
        return '"' .. v:gsub('[%c\\"]', function(c)
            if c == "\\" or c == '"' then return "\\" .. c end
            return string.format("\\u%04x", c:byte())
        end) .. '"'
    elseif t == "boolean" then
        return v and "true" or "false"
    elseif v == nil then
        return "null"
    elseif t == "table" then
        local parts = {}
        for key, value in pairs(v) do
            parts[#parts + 1] = mod.log_encode_value(tostring(key)) .. ":" .. mod.log_encode_value(value)
        end
        return "{" .. table.concat(parts, ",") .. "}"
    end
    return mod.log_encode_value(tostring(v))
end

-- ---------------------------------------------------------------------------
-- Debug log: <mod folder>/la_debug.log, rewritten each game session and flushed
-- per line so it survives a crash. Lines also go to the console log via mod:info.
-- ---------------------------------------------------------------------------

local debug_state = mod:persistent_table("_la_debug")
local MAX_LOGS_PER_ERROR = 5
debug_state.error_counts = debug_state.error_counts or {}

function mod.dlog(fmt, ...)
    local ok, line = pcall(string.format, fmt, ...)
    if not ok then line = "bad debug format: " .. tostring(fmt) end
    pcall(mod.info, mod, "%s", line)
    if not debug_state.file then
        debug_state.file = raw_io.open("./../mods/LoadoutAnalyzer/la_debug.log", "w")
        if not debug_state.file then return end
    end
    pcall(function()
        debug_state.file:write(raw_os.date("%H:%M:%S"), " ", line, "\n")
        debug_state.file:flush()
    end)
end

function mod.debug_close()
    if debug_state.file then
        pcall(debug_state.file.close, debug_state.file)
        debug_state.file = nil
    end
end

-- Runs fn so an error can't reach the game. Returns xpcall's results. The error and
-- callstack go to the log, and the first of each name also goes to chat.
function mod.guard(name, fn, ...)
    return xpcall(fn, function(err)
        local count = (debug_state.error_counts[name] or 0) + 1
        debug_state.error_counts[name] = count
        if count <= MAX_LOGS_PER_ERROR then
            mod.dlog("ERROR in %s: %s\n%s", name, tostring(err), Script and Script.callstack() or "(no callstack)")
        end
        if count == 1 then
            mod:echo("%s", mod:localize("echo_error", name, tostring(err)))
        end
        return err
    end, ...)
end
