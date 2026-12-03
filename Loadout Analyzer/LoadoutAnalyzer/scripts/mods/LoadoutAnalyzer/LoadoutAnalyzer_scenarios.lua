local mod = get_mod("LoadoutAnalyzer")

-- ---------------------------------------------------------------------------
-- Saved scenarios: every option the window edits, one JSON file each, in the mod's scenarios
-- folder. Files are checked as they're read, because they can be edited or swapped by hand.
--
-- Lua can't make or list a folder, so both go through Windows' API with LuaJIT's ffi. Never
-- io.popen: see the history file.
-- ---------------------------------------------------------------------------

local FOLDER = "./../mods/LoadoutAnalyzer/scenarios/"
local WINDOWS_FOLDER = "..\\mods\\LoadoutAnalyzer\\scenarios"
local VERSION = 1
local MAX_SLUG_BYTES = 40
-- These open a device instead of a file on Windows, whatever the extension.
local RESERVED = { con = true, prn = true, aux = true, nul = true }
for i = 1, 9 do
    RESERVED["com" .. i], RESERVED["lpt" .. i] = true, true
end

function mod.scenarios_clean_name(name)
    return (tostring(name or ""):gsub("^%s+", ""):gsub("%s+$", ""))
end

-- fopen and FindFirstFileA use the system's code page, so only plain ASCII goes in a file name.
-- A hash keeps names apart once anything else has been replaced.
function mod.scenarios_file_name(name)
    local slug = name:gsub("[^%w%-_ ]", "_"):sub(1, MAX_SLUG_BYTES)
    if slug == name and not RESERVED[slug:lower()] then return slug .. ".json" end
    local hash = 0
    for i = 1, #name do
        hash = (hash * 31 + name:byte(i)) % 4294967296
    end
    return string.format("%s_%08x.json", slug, hash)
end

function mod.scenarios_make_folder(ffi, path)
    -- Fails harmlessly on a mod reload, when this is already declared.
    pcall(ffi.cdef, "int CreateDirectoryA(const char *path, void *attributes);")
    -- Fails when it already exists too, so whether a file opens is what counts.
    ffi.C.CreateDirectoryA(path, nil)
end

local function whole_number(value, default, low, high)
    local number = math.floor(tonumber(value) or default)
    return math.max(low, math.min(high, number))
end

local function table_or_empty(value)
    return type(value) == "table" and value or {}
end

local function clean_coherency(saved)
    local partners = {}
    for slot = 1, mod.coherency_num_partners() do
        -- The file's keys are strings. An aura this version doesn't have reads as Off.
        local aura = saved[tostring(slot)]
        partners[slot] = type(aura) == "string" and aura or false
    end
    return partners
end

local function clean_build_state(saved)
    local values = {}
    for key, value in pairs(saved) do
        local number = tonumber(value)
        if type(key) == "string" and number then values[key] = math.max(0, math.floor(number)) end
    end
    return values
end

-- The internal name, like "ogryn", or nil without a player.
local function current_class()
    local player = Managers.player:local_player(1)
    local profile = player and player:profile()
    return profile and profile.archetype and profile.archetype.name
end

local function class_name(class)
    return mod.game_text("loc_class_" .. class .. "_name", class)
end

-- Anything unknown falls back as mod.drill_settings does.
local function clean(data)
    local limits = mod.catalog.time_limits
    local wave = mod.catalog_entry("scenarios", data.wave) or mod.catalog.scenarios[1]
    local boost = mod.catalog_entry("boosts", data.boost) or mod.catalog.boosts[1]
    local difficulty = mod.catalog_entry("difficulties", data.difficulty) or mod.catalog_entry("difficulties", "damnation")
    return {
        class = type(data.class) == "string" and data.class or nil,
        wave = wave.id,
        boost = boost.id,
        difficulty = difficulty.id,
        time_limit = whole_number(data.time_limit, mod.catalog.default_time_limit, limits.min, limits.max),
        refill = data.refill ~= false,
        hostile = data.hostile == true,
        label = type(data.label) == "string" and data.label or "",
        custom = mod.wave_clean(table_or_empty(data.custom)),
        havoc = mod.havoc_clean(table_or_empty(data.havoc)),
        coherency = clean_coherency(table_or_empty(data.coherency)),
        build_state = clean_build_state(table_or_empty(data.build_state)),
    }
end

local function current_options()
    local settings = mod.drill_settings()
    return {
        version = VERSION,
        class = current_class(),
        wave = settings.scenario.id,
        boost = settings.boost.id,
        difficulty = settings.difficulty.id,
        time_limit = settings.time_limit,
        refill = settings.refill,
        hostile = settings.hostile,
        label = settings.label,
        custom = mod:get("drill_custom") or {},
        havoc = mod:get("havoc") or {},
        coherency = mod:get("drill_coherency") or {},
        build_state = mod:get("build_state") or {},
    }
end

local function open_scenario(file_name, mode)
    return mod.raw_io.open(FOLDER .. file_name, mode)
end

-- Returns "saved", "no_name", "exists" (unless told to replace) or "failed".
function mod.scenarios_save(name, replace)
    name = mod.scenarios_clean_name(name)
    if name == "" then return "no_name" end
    local file_name = mod.scenarios_file_name(name)
    if not replace then
        local existing = open_scenario(file_name, "rb")
        if existing then
            pcall(existing.close, existing)
            return "exists"
        end
    end
    if mod.raw_ffi then pcall(mod.scenarios_make_folder, mod.raw_ffi, WINDOWS_FOLDER) end
    local file = open_scenario(file_name, "wb")
    if not file then
        mod.dlog("scenario save failed: can't open %s", file_name)
        return "failed"
    end
    local options = current_options()
    options.name = name
    local ok = pcall(file.write, file, mod.log_encode_value(options), "\n")
    pcall(file.close, file)
    mod.dlog("scenario saved: %s (%s)", file_name, tostring(ok))
    return ok and "saved" or "failed"
end

local function read_scenario(file_name)
    local file = open_scenario(file_name, "rb")
    if not file then return nil end
    local read_ok, text = pcall(file.read, file, "*a")
    pcall(file.close, file)
    local ok, data = pcall(cjson.decode, read_ok and text or "")
    if not ok or type(data) ~= "table" then
        mod.dlog("scenario ignored, can't read it: %s", file_name)
        return nil
    end
    local name = type(data.name) == "string" and data.name or file_name:gsub("%.json$", "")
    return { name = name, options = clean(data) }
end

-- Every readable scenario, sorted by name. Only runs when the Load screen opens, and the files
-- are tiny. A folder that isn't there yet is simply an empty list.
function mod.scenarios_list()
    local entries = {}
    if not mod.raw_ffi then return entries end
    local ok, found = pcall(mod.history_find_files, mod.raw_ffi, WINDOWS_FOLDER .. "\\*.json")
    for _, file_name in ipairs(ok and found or {}) do
        entries[#entries + 1] = read_scenario(file_name)
    end
    table.sort(entries, function(a, b) return a.name:lower() < b.name:lower() end)
    return entries
end

function mod.scenarios_row(entry)
    local options = entry.options
    local difficulty = mod.catalog_entry("difficulties", options.difficulty)
    local difficulty_name = difficulty.opens_havoc_menu and mod.havoc_name(options.havoc) or difficulty.name
    local wave = mod.catalog_entry("scenarios", options.wave)
    local enemies = 0
    if wave.opens_wave_menu then
        enemies = mod.wave_total_of(options.custom)
    else
        for _, spawn in ipairs(wave.spawns) do enemies = enemies + spawn.count end
    end
    local title = options.class and string.format("%s (%s)", entry.name, class_name(options.class)) or entry.name
    return mod:localize("scenarios_row", title, difficulty_name, options.time_limit, enemies)
end

-- Build State is one setting shared by every class, and its stacks only mean something to the
-- class they were chosen on, so a scenario from another class leaves it alone. Returns the text
-- that says what happened.
function mod.scenarios_apply(entry)
    local options = entry.options
    local class = current_class()
    local other_class = options.class and class and options.class ~= class
    mod:set("drill_scenario", options.wave)
    mod:set("drill_boost", options.boost)
    mod:set("drill_difficulty", options.difficulty)
    mod:set("drill_time_limit", options.time_limit)
    mod:set("drill_refill", options.refill)
    mod:set("drill_hostile", options.hostile)
    mod:set("drill_label", options.label)
    mod:set("drill_custom", options.custom)
    mod:set("havoc", options.havoc)
    mod:set("drill_coherency", options.coherency)
    if not other_class then mod:set("build_state", options.build_state) end
    mod.dlog("scenario loaded: %s, made for %s, playing %s", entry.name, tostring(options.class), tostring(class))
    if other_class then return mod:localize("scenarios_loaded_other_class", entry.name, class_name(options.class)) end
    return mod:localize("scenarios_loaded", entry.name)
end
