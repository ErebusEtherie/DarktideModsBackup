local mod = get_mod("LoadoutAnalyzer")

-- ---------------------------------------------------------------------------
-- Saved runs, for the History screen. Every drill and recording is a la_rec_*.jsonl file.
--
-- A list row needs only the file's first line (start) and last (summary), and a long mission's
-- file can run to megabytes, so only those are read, for only the page on screen. The whole file
-- is read just for a run that never finished, to rebuild its totals.
--
-- Lua can't list a folder, so this calls Windows' FindFirstFile through LuaJIT's ffi, once per
-- session. Never io.popen: it opens a console window and freezes the game until the command ends.
-- Names are also kept in the mod's settings, for when the call isn't available.
-- ---------------------------------------------------------------------------

local SEARCH_PATTERN = "..\\mods\\LoadoutAnalyzer\\la_rec_*.jsonl"
local FILE_NAME = "la_rec_[%w_]+%.jsonl"
-- Comfortably more than a summary line, even with every enemy type in its breakdown.
local TAIL_BYTES = 32768
local HIT_KINDS = { "ranged", "melee", "other" }
local NOT_A_HIT = { blocked = true, dodged = true, friendly_fire = true }

local file_names
local entries = {}

-- The file names matching a search pattern, or nil if the search failed, including when nothing
-- matched: Windows reports both the same way, and the saved names cover either.
function mod.history_find_files(ffi, pattern)
    -- Fails harmlessly on a mod reload, when these are already declared.
    pcall(ffi.cdef, [[
        typedef struct {
            uint32_t attributes;
            uint32_t created[2], accessed[2], written[2];
            uint32_t size_high, size_low, reserved0, reserved1;
            char name[260];
            char short_name[14];
        } la_find_data;
        void *FindFirstFileA(const char *pattern, la_find_data *data);
        int FindNextFileA(void *handle, la_find_data *data);
        int FindClose(void *handle);
    ]])
    local data = ffi.new("la_find_data")
    local handle = ffi.C.FindFirstFileA(pattern, data)
    -- INVALID_HANDLE_VALUE
    if ffi.cast("intptr_t", handle) == ffi.cast("intptr_t", -1) then return nil end
    local names = {}
    repeat
        names[#names + 1] = ffi.string(data.name)
    until ffi.C.FindNextFileA(handle, data) == 0
    ffi.C.FindClose(handle)
    return names
end

local function scan_folder()
    if not mod.raw_ffi then return nil end
    local ok, found = pcall(mod.history_find_files, mod.raw_ffi, SEARCH_PATTERN)
    if not ok or not found then return nil end
    local names = {}
    for _, line in ipairs(found) do
        local name = line:match(FILE_NAME)
        if name then names[#names + 1] = name end
    end
    return names
end

local function newest_first(names)
    -- Names start with the time they were made. A set, because a list can repeat a saved name.
    local seen, sorted = {}, {}
    for _, name in ipairs(names) do
        if not seen[name] then
            seen[name] = true
            sorted[#sorted + 1] = name
        end
    end
    table.sort(sorted, function(a, b) return a > b end)
    return sorted
end

local function load_file_names()
    if not file_names then
        file_names = newest_first(scan_folder() or mod:get("history_files") or {})
        mod:set("history_files", file_names)
    end
    return file_names
end

-- Called when a recording starts, so it's listed without another scan.
function mod.history_note_file(name)
    local names = newest_first({ name, unpack(file_names or mod:get("history_files") or {}) })
    if file_names then file_names = names end
    mod:set("history_files", names)
end

local function decode(line)
    local ok, event = pcall(cjson.decode, line)
    return ok and type(event) == "table" and event or nil
end

local function read_entry(name)
    if entries[name] then return entries[name] end
    local file = mod.raw_io.open(mod.REC_DIR .. name, "rb")
    if not file then return nil end
    local ok, first_line, tail = pcall(function()
        local head = file:read("*l")
        local size = file:seek("end")
        file:seek("set", math.max(0, size - TAIL_BYTES))
        return head, file:read("*a")
    end)
    pcall(file.close, file)
    local start = ok and first_line and decode(first_line)
    if not start or start.kind ~= "start" then return nil end
    local last_line = tail and tail:match("([^\r\n]+)[\r\n]*$")
    local summary = last_line and last_line:find('"kind":"summary"', 1, true) and decode(last_line) or nil
    local entry = { name = name, start = start, summary = summary }
    entries[name] = entry
    return entry
end

-- The page's runs, newest first, and how many there are in all. A file that's gone or
-- unreadable drops out of the list, and the next one takes its place.
function mod.history_page(page, per_page)
    local names = load_file_names()
    local active = mod.rec_state.active and mod.rec_state.file_name
    local shown, i, skipped = {}, 1, 0
    local first = (page - 1) * per_page + 1
    while names[i] and #shown < per_page do
        if names[i] == active then
            skipped, i = skipped + 1, i + 1
        else
            local entry = read_entry(names[i])
            if not entry then
                table.remove(names, i)
            else
                if i - skipped >= first then shown[#shown + 1] = entry end
                i = i + 1
            end
        end
    end
    return shown, #names - (active and skipped or 0)
end

-- Totals from a file's events, as la_stats.py rebuilds them. Ammo, toughness and whether a dodge
-- or block helped are only worked out when a recording stops, so they're left out.
local function rebuild_summary(name)
    local file = mod.raw_io.open(mod.REC_DIR .. name, "rb")
    if not file then return nil end
    local s = { by_attack = {}, by_breed = {}, by_swing = {}, by_other = {}, damage = 0, raw_damage = 0, hits = 0, kills = 0, health_lost = 0, hits_taken = 0 }
    local function add(key, amount) s[key] = (s[key] or 0) + amount end
    for line in file:lines() do
        local event = decode(line)
        local kind = event and event.kind
        if event and event.t then s.duration = event.t end
        if kind == "hit" and not event.not_enemy then
            local hit_kind = event.hit_kind or "other"
            local dealt, raw, killed = event.dmg or 0, event.raw or 0, event.kill and 1 or 0
            add("hits", 1); add("damage", dealt); add("raw_damage", raw); add("kills", killed)
            add(hit_kind .. "_hits", 1); add(hit_kind .. "_damage", dealt); add(hit_kind .. "_raw_damage", raw); add(hit_kind .. "_kills", killed)
            if event.can_crit and dealt > 0 then
                add(hit_kind .. "_crit_capable", 1)
                add(hit_kind .. "_crit_hits", event.crit and 1 or 0)
                add(hit_kind .. "_weakspot_hits", event.ws and 1 or 0)
            end
            s.first_hit_t = s.first_hit_t or event.t
            s.last_hit_t = event.t
            s[hit_kind .. "_first_t"] = s[hit_kind .. "_first_t"] or event.t
            s[hit_kind .. "_last_t"] = event.t
            if event.swing then
                local swing = s.by_swing[event.swing] or { hits = 0, damage = 0, kills = 0, crit_capable = 0, crit_hits = 0, weakspot_hits = 0 }
                s.by_swing[event.swing] = swing
                swing.hits, swing.damage, swing.kills = swing.hits + 1, swing.damage + dealt, swing.kills + killed
                if event.can_crit and dealt > 0 then
                    swing.crit_capable = swing.crit_capable + 1
                    swing.crit_hits = swing.crit_hits + (event.crit and 1 or 0)
                    swing.weakspot_hits = swing.weakspot_hits + (event.ws and 1 or 0)
                end
            end
            if hit_kind == "other" and (dealt > 0 or killed > 0) then
                local source = mod.rec_other_source(event.prof, event.atk)
                local other = s.by_other[source] or { hits = 0, damage = 0, kills = 0 }
                s.by_other[source] = other
                other.hits, other.damage, other.kills = other.hits + 1, other.damage + dealt, other.kills + killed
            end
            local attack = event.atk or "other"
            s.by_attack[attack] = s.by_attack[attack] or { hits = 0, damage = 0 }
            s.by_attack[attack].hits = s.by_attack[attack].hits + 1
            s.by_attack[attack].damage = s.by_attack[attack].damage + dealt
            local breed = event.breed or "unknown"
            s.by_breed[breed] = s.by_breed[breed] or { hits = 0, damage = 0, kills = 0 }
            s.by_breed[breed].hits = s.by_breed[breed].hits + 1
            s.by_breed[breed].damage = s.by_breed[breed].damage + dealt
            s.by_breed[breed].kills = s.by_breed[breed].kills + killed
            if event.armor then
                local armor = s.by_breed[breed].armor or {}
                s.by_breed[breed].armor = armor
                armor[event.armor] = (armor[event.armor] or 0) + 1
            end
        elseif kind == "crit_roll" then
            local prefix = event.atk == "melee" and "melee_" or "ranged_"
            add(prefix .. "rolls", 1)
            add(prefix .. "crits", event.crit and 1 or 0)
            add(prefix .. "expected", event.chance or 0)
        elseif kind == "shot" then
            add("shots", 1)
        elseif kind == "build_state" then
            s.state = event.text
        elseif kind == "hit_taken" then
            add("health_lost", event.health or event.dmg or 0)
            if event.through or not NOT_A_HIT[event.res] then add("hits_taken", 1) end
        end
    end
    pcall(file.close, file)
    for _, hit_kind in ipairs(HIT_KINDS) do
        s[hit_kind .. "_hits"] = s[hit_kind .. "_hits"] or 0
    end
    return s
end

-- A run the report can show, or nil if it can't be read.
function mod.history_load(entry)
    if entry.summary then
        return { start = entry.start, summary = entry.summary, finished = true }
    end
    local summary = rebuild_summary(entry.name)
    return summary and { start = entry.start, summary = summary, finished = false }
end
