-- Automation | Sicarius | TioKill
-- Bounded, local-only diagnostics. No disk I/O in the input path.
local Diagnostics = {}
Diagnostics.__index = Diagnostics
local LIMIT, TEXT_LIMIT = 64, 512
local LOG_PATH = "./../mods/Automation/Automation-session.log"
local function clock()
    local timer = Managers and Managers.time
    if timer and timer.time then
        local ok, t = pcall(timer.time, timer, "main")
        if ok and type(t) == "number" and t == t then return t end
    end
    return 0
end
local function clean(value)
    return tostring(value):sub(1, TEXT_LIMIT):gsub("[\r\n\t]", " ")
end
function Diagnostics:new(mod)
    local lib = Mods and Mods.lua and Mods.lua.io or io
    local self = setmetatable({mod = mod, io = lib, events = {}, features = {}, count = 0,
        cursor = 0, dirty = false, next_flush = 0, next_heartbeat = 0, writes = 0,
        path = LOG_PATH, available = lib and type(lib.open) == "function" or false}, Diagnostics)
    self:event("session", "start", "Automation " .. tostring(mod.version))
    self:flush(true) -- truncate the previous session even before a mission is loaded
    return self
end
function Diagnostics:event(name, status, detail)
    self.cursor = self.cursor % LIMIT + 1
    local entry = self.events[self.cursor]
    if not entry then entry = {}; self.events[self.cursor] = entry end
    entry.t, entry.name, entry.status, entry.detail = clock(), clean(name), clean(status), clean(detail or "")
    self.count = math.min(LIMIT, self.count + 1)
    self.dirty = true
end
function Diagnostics:register(name)
    if not self.features[name] then
        self.features[name] = {failures = 0, retry_at = 0, status = "ready"}
        self:event(name, "ready")
    end
    return self.features[name]
end
function Diagnostics:_finish(name, t, ok, ...)
    local feature = self.features[name]
    if ok then
        feature.observed = true
        if feature.status == "retry" then
            feature.status, feature.failures, feature.retry_at = "ready", 0, 0
            self:event(name, "recovered")
        end
    else
        feature.failures = feature.failures + 1
        feature.retry_at = t + math.min(30, 2 ^ math.min(feature.failures - 1, 5))
        feature.status = "retry"
        self:event(name, "retry", select(1, ...))
    end
    return ok, ...
end
function Diagnostics:call(name, fn, ...)
    local feature = self.features[name] or self:register(name)
    local t = clock()
    -- Handle timer rewind without retaining a cooldown from a previous time domain.
    if feature.last_t and t < feature.last_t then feature.retry_at = t end
    feature.last_t = t
    if t < feature.retry_at then return false end
    return self:_finish(name, t, pcall(fn, ...))
end
function Diagnostics:retrying(name)
    local feature = self.features[name]
    return feature and feature.status == "retry" and clock() >= feature.retry_at
end
function Diagnostics:flush(force)
    local t = clock()
    if not force and (not self.dirty or t < self.next_flush) then return end
    self.next_flush = t + 5
    if not self.available then return end
    local ok = pcall(function()
        local file, err = self.io.open(self.path, "w")
        if not file then error(err or "log open failed") end
        local wrote, reason = pcall(function()
            assert(file:write("Automation session log / ", tostring(self.mod.version), "\n"))
            assert(file:write("Local only; last 64 events. Full game session is not simulated by startup checks.\n"))
            for name, state in pairs(self.features) do
                assert(file:write("MODULE ", name, " ", state.status, state.observed and " observed" or " initialized", "\n"))
            end
            local first = self.count == LIMIT and self.cursor % LIMIT + 1 or 1
            for i = 0, self.count - 1 do
                local e = self.events[(first + i - 1) % LIMIT + 1]
                assert(file:write(string.format("%.3f %s %s %s\n", e.t, e.name, e.status, e.detail)))
            end
        end)
        file:close()
        if not wrote then error(reason) end
    end)
    if ok then self.writes = self.writes + 1; self.dirty = false; self.write_error = nil
    else
        self.write_error = "session log is not writable"
        -- Retry on a later heartbeat. An unwritable log never stops gameplay.
        self.next_flush = t + 30
    end
end
function Diagnostics:update()
    local t = clock()
    if t >= self.next_heartbeat then
        self.next_heartbeat = t + 60
        self:event("session", "heartbeat", self.mod:ready() and "enabled" or "disabled")
        if self.mod.health_summary then
            local ok,summary = pcall(self.mod.health_summary)
            if ok then self:event("runtime", "snapshot", summary) end
        end
    end
    self:flush(false)
end
return Diagnostics
