local mod = get_mod("LanternLoadout")
local prefix = "LanternLoadout/scripts/mods/LanternLoadout/"
local A = mod:io_dofile(prefix .. "adapter")
local C = A.Core
local Fetch = mod:io_dofile(prefix .. "fetch")
local Store = mod:io_dofile(prefix .. "storage")
local Transaction = mod:io_dofile(prefix .. "transaction")
local VIEW = "lantern_loadout_view"
mod.VERSION = "2.4.2" -- kept equal to info.json by tools/build_release.py
-- kind: info | busy | ok | warn | error (drives the status bar colour)
local state = {status = "Copy a Gameslantern build link, then open this window, or paste it above.", kind = "info",
    choices = {}, apply_talents = true, consent = {}, generation = 0, revision = 0, log = {}}
mod.state, mod.adapter = state, A
local function setting(id, default)
    local value = mod.get and mod:get(id)
    if value == nil then return default end
    return value
end
-- DMF's mod:get returns a deep copy of table settings on every call. The
-- History, Loadouts and Favourites lists are read many times per screen update,
-- so they are read once and then kept in memory; writes go to both.
local stored = {}
local function stored_table(id)
    local value = stored[id]
    if value == nil then
        value = mod.get and mod:get(id)
        value = type(value) == "table" and value or {}
        stored[id] = value
    end
    return value
end
local function store_table(id, value)
    stored[id] = value
    if mod.set then pcall(mod.set, mod, id, value) end
end
local function plain(err) return C.clean(C.error_text((C.error_message(err):gsub("^[^\n]-%.lua:%d+:%s*", "")))) end
local function message(text, kind) state.status, state.kind = tostring(text), kind or "info"; state.revision = state.revision + 1 end
mod.message = message
local function changed()
    state.consent = {}; state.plan = nil; state.result = nil; state.pending_apply = nil
    state.generation = state.generation + 1; state.revision = state.revision + 1
end
-- Gameslantern lets only web browsers in (a Cloudflare check the mod doesn't try to
-- pass). Remembered for 30 minutes, so imports go straight to the browser meanwhile.
local BLOCK_SECONDS = 1800
local function wall_clock() local ok, t = pcall((Mods and Mods.lua and Mods.lua.os or os).time); return ok and t or nil end
-- Kept in the settings by the real clock, so the next game session knows too.
local function block()
    state.blocked_until = Application.time_since_launch() + BLOCK_SECONDS
    pcall(mod.set, mod, "blocked_at", wall_clock())
end
local function blocked()
    if state.blocked_until == nil then
        local at, t = mod:get("blocked_at"), wall_clock()
        local left = type(at) == "number" and t and BLOCK_SECONDS - (t - at) or 0
        state.blocked_until = Application.time_since_launch() + (left > 0 and left < BLOCK_SECONDS + 1 and left or 0)
    end
    return state.blocked_until > Application.time_since_launch()
end
local function open_in_browser(url, quiet)
    block()
    -- Downloads is watched for 10 minutes, even with the window closed.
    state.watch_until = Application.time_since_launch() + 600
    local ok, err = true, nil
    if not quiet then ok, err = pcall(Fetch.open, url) end
    if not ok then return message(plain(err), "error") end
    message("Gameslantern only lets web browsers in right now" .. (quiet and "" or ", so the build opened in your browser") ..
        ". Press Ctrl+S on the build page there (save as \"Webpage, HTML only\" for an instant save); it loads here by itself while this window is open.", "info")
end
mod.open_in_browser = open_in_browser
-- Browse's stand-in while the list is blocked: the class's builds on the website.
function mod.open_builds_page(class)
    local slug = tostring(C.class_names[class] or ""):lower():gsub(" ", "-")
    local ok, err = pcall(Fetch.open, "https://darktide.gameslantern.com/builds" .. (slug ~= "" and "/" .. slug or ""))
    message(ok and "Gameslantern opened in your browser. Open a build there and press Ctrl+S (save as \"Webpage, HTML only\" for an instant save); it loads here by itself." or plain(err), ok and "info" or "error")
end
local function safely(fn)
    local ok, err = pcall(fn)
    if not ok then message(plain(err), "error"); mod:warning("%s", tostring(err)) end
    return ok
end
local function view_open() return Managers.ui and Managers.ui:view_active(VIEW) end
-- Recently imported builds, newest first, kept in this mod's DMF settings.
local HISTORY_MAX = 15
function mod.history() return stored_table("history") end
local function today()
    local os_api = Mods and Mods.lua and Mods.lua.os or os
    local ok, value = pcall(os_api.date, "%Y-%m-%d %H:%M")
    return ok and value or ""
end
function mod.record_history(build, applied_label)
    local link = build and C.url(build.source)
    if not link then return end
    local list, entry = mod.history(), nil
    for i, e in ipairs(list) do if e.id == build.id then entry = table.remove(list, i); break end end
    entry = entry or {}
    entry.id, entry.url, entry.name, entry.class = build.id, link, build.name, build.class_name or build.class
    entry.author, entry.patch, entry.imported = build.author, build.patch, today()
    entry.digest = C.digest(build)
    if applied_label then
        entry.applied, entry.applied_at, entry.applied_digest = applied_label, today(), entry.digest
        entry.update = nil
    end
    table.insert(list, 1, entry)
    while #list > HISTORY_MAX do table.remove(list) end
    store_table("history", list)
end
-- Which build is on which loadout, per character (preset id -> build record).
function mod.loadout_builds(character)
    local all = stored_table("loadout_builds")
    if character == nil then return all end
    return type(all[tostring(character)]) == "table" and all[tostring(character)] or {}
end
local function record_loadout(plan)
    local link = plan.build and C.url(plan.build.source)
    if not (link and plan.character and plan.slot) then return end
    local all = mod.loadout_builds()
    local mine = type(all[tostring(plan.character)]) == "table" and all[tostring(plan.character)] or {}
    mine[tostring(plan.slot)] = {id = plan.build.id, url = link, name = plan.build.name, author = plan.build.author,
        applied_at = today(), digest = C.digest(plan.build)}
    all[tostring(plan.character)] = mine
    store_table("loadout_builds", all)
end
mod.record_loadout = record_loadout
-- Remembers the newest version seen of a build, for the Loadouts tab.
local function note_latest(build)
    local all, dirty = mod.loadout_builds(), false
    for _, mine in pairs(all) do
        for _, rec in pairs(type(mine) == "table" and mine or {}) do
            if type(rec) == "table" and rec.id == build.id then rec.latest_digest, rec.latest_modified, dirty = C.digest(build), build.modified, true end
        end
    end
    if dirty then store_table("loadout_builds", all) end
end
mod.note_latest = note_latest
-- Rows for the Loadouts tab: every loadout of this character and its build.
function mod.loadout_rows()
    local ok, c = pcall(A.context)
    if not ok then return nil, plain(c) end
    local presets = A.presets and A.presets() or {}
    local records, history = mod.loadout_builds(c.character), mod.history()
    local by_id = {}
    for _, e in ipairs(history) do by_id[e.id] = e end
    local rows = {}
    for i, preset in ipairs(presets) do
        local rec = records[tostring(preset.id)]
        local legacy
        if not rec then
            -- Builds applied before 1.5.0 only remember "Loadout N".
            for _, e in ipairs(history) do
                if not legacy and e.applied and tostring(e.applied):match("^Loadout (%d+)") == tostring(i)
                    and (e.class == C.class_names[c.profile.archetype.name] or e.class == c.profile.archetype.name) then legacy = e end
            end
        end
        local row = {index = i, id = preset.id, label = A.slot_label(preset.id), selected = preset.id == c.slot}
        -- Build Tracker (optional mod): how the build on this loadout did in missions.
        local tracker = get_mod("BuildTracker")
        if tracker and tracker.summary_for then local ok, text = pcall(tracker.summary_for, c.character, preset.id); row.stats = ok and text or nil end
        if rec then
            local latest = rec.latest_digest or (by_id[rec.id] and by_id[rec.id].digest)
            row.build = {url = rec.url, name = rec.name, author = rec.author, applied_at = rec.applied_at}
            row.changes = latest and C.digest_changes(rec.digest, latest) or {}
        elseif legacy then
            row.build = {url = legacy.url, name = legacy.name, author = legacy.author, applied_at = legacy.applied_at}
            row.changes = legacy.update and legacy.update.changes or {}
        end
        rows[#rows + 1] = row
    end
    return rows
end
-- Clicking a loadout imports its build; Apply always targets the loadout selected in Inventory.
function mod.loadout_open(index)
    local rows = mod.loadout_rows() or {}
    local row = rows[index]
    if not row then return end
    if not row.build then message(row.label .. " has no build from Lantern Loadout. Import one, then Apply while it is selected in Inventory.", "info"); return end
    if not mod.import_url(row.build.url) then return end
    if not row.selected then
        state.loadout_hint = row.label
        message("Downloading " .. tostring(row.build.name) .. ". Apply changes the loadout selected in Inventory, so select " .. row.label .. " there first to update it.", "busy")
    end
end
-- Browse: one page of Gameslantern's build list at a time.
state.br = {sort = "relevant", page = 1}
-- Browse remembers its sort order and filters (not the class: that follows your character).
do
    local prefs = mod:get("browse_prefs")
    if type(prefs) == "table" then
        for _, s in ipairs(C.browse_sorts) do if prefs.sort == s then state.br.sort = s end end
        for _, f in ipairs(C.browse_filters) do if C.filter_option(f.key, prefs[f.key]) then state.br[f.key] = prefs[f.key] end end
    end
end
local function character_class()
    local ok, c = pcall(A.context)
    return ok and c.profile.archetype.name or nil
end
local function class_key() return character_class() or "veteran" end
-- Browse shows the class of the character you play; after switching
-- characters it moves to the new class (a class picked with < > stays until then).
function mod.browse_follow_character()
    local br, current = state.br, character_class()
    if not current or current == br.character then return false end
    local first = br.character == nil
    br.character = current
    if first and br.class then return false end
    br.class, br.page, br.entries, br.total_pages, br.error = current, 1, nil, nil, nil
    -- A page still downloading for the old class is replaced when it arrives.
    br.reload = br.job ~= nil
    for _, f in ipairs(C.browse_filters) do if br[f.key] and not C.filter_fits(f.key, br[f.key], current) then br[f.key] = nil end end
    br.owned = nil
    state.revision = state.revision + 1
    return true
end
function mod.browse_load(opts)
    local br = state.br
    opts = opts or {}
    if not opts.class then mod.browse_follow_character() end
    br.class = opts.class or br.class or class_key()
    br.sort = opts.sort or br.sort
    br.page = opts.page or br.page or 1
    if opts.query ~= nil then br.query = C.search_query(opts.query) end
    if opts.favs ~= nil then br.favs = opts.favs end
    -- Filters (weapon types, talents, role, difficulty, content): an id, or false
    -- for any; an option the class can't use is dropped.
    local filters, key_parts = {}, {}
    for _, f in ipairs(C.browse_filters) do
        if opts[f.key] ~= nil then br[f.key] = opts[f.key] or nil end
        if br[f.key] and not C.filter_fits(f.key, br[f.key], br.class) then br[f.key] = nil end
        filters[f.key], key_parts[#key_parts + 1] = br[f.key], br[f.key] or ""
    end
    local prefs_key = br.sort .. "|" .. table.concat(key_parts, "|")
    if prefs_key ~= br.saved_prefs then
        br.saved_prefs = prefs_key
        local prefs = {sort = br.sort}
        for _, f in ipairs(C.browse_filters) do prefs[f.key] = br[f.key] end
        mod:set("browse_prefs", prefs)
    end
    if br.favs then state.revision = state.revision + 1; return end
    local key = br.class .. "|" .. br.sort .. "|" .. br.page .. "|" .. (br.query or "") .. "|" .. table.concat(key_parts, "|")
    if br.job then br.reload = br.job_key ~= key; state.revision = state.revision + 1; return end
    if blocked() then br.blocked, br.error = true, Fetch.explain(403, nil, true, true); state.revision = state.revision + 1; return end
    br.job_key = key
    local ok, url = pcall(C.browse_url, br.class, br.sort, br.page, br.query, filters)
    if not ok then br.error = plain(url); state.revision = state.revision + 1; return end
    local started, job = pcall(Fetch.start_list, url)
    if not started then br.error = plain(job); state.revision = state.revision + 1; return end
    br.job, br.error, br.loading = job, nil, true
    state.revision = state.revision + 1
end
-- The weapons you own, read once per window opening (nil while loading or
-- when unavailable). Gameslantern's names are English, so other game
-- languages don't get these marks.
function mod.browse_owned()
    local br = state.br
    local o = br.owned
    if o then return o.list end
    br.owned = {}
    local lang_ok, language = pcall(function() return Managers.localization:language() end)
    if lang_ok and type(language) == "string" and language ~= "en" then return nil end
    local ok, c = pcall(A.context)
    if not ok or not A.owned_weapons then return nil end
    local mine = br.owned
    local started, promise = pcall(A.owned_weapons, c.character)
    if not started then return nil end
    promise:next(function(list)
        if state.br.owned == mine then mine.list = list; state.revision = state.revision + 1 end
    end):catch(function() end)
    return mine.list
end
function mod.browse_class(step)
    local br, list = state.br, C.browse_classes
    local index = 1
    for i, c in ipairs(list) do if c.key == (br.class or class_key()) then index = i end end
    mod.browse_load({class = list[(index - 1 + step) % #list + 1].key, page = 1, favs = state.br.favs or nil})
end
-- Favourite builds (kept in this mod's settings, any class).
function mod.favorites() return stored_table("favorites") end
local favorite_ids
function mod.is_favorite(id)
    if not favorite_ids then
        favorite_ids = {}
        for _, f in ipairs(mod.favorites()) do favorite_ids[f.id] = true end
    end
    return favorite_ids[id] == true
end
function mod.toggle_favorite(entry)
    local link = entry and C.url(entry.url or entry.source)
    if not link then return end
    local id = C.build_id(link)
    local list = mod.favorites()
    for i, f in ipairs(list) do
        if f.id == id then
            table.remove(list, i)
            favorite_ids = nil; store_table("favorites", list)
            message("Removed " .. tostring(f.name) .. " from favourites.", "info"); return false
        end
    end
    table.insert(list, 1, {id = id, url = link, name = entry.name, author = entry.author, class = entry.class_key or entry.class,
        likes = entry.likes, weapons = entry.weapons, live = entry.live, patch = entry.patch, updated = entry.updated,
        skills = entry.skills, roles = entry.roles})
    while #list > 100 do table.remove(list) end
    favorite_ids = nil; store_table("favorites", list)
    message("Added " .. tostring(entry.name) .. " to favourites (Browse > Favourites).", "ok")
    return true
end
function mod.favorite_entries(class)
    local out = {}
    for _, f in ipairs(mod.favorites()) do
        if not class or f.class == class or f.class == C.class_names[class] then
            out[#out + 1] = {url = f.url, id = f.id, name = f.name or "Build", author = f.author or "", likes = f.likes or 0,
                live = f.live ~= false, patch = f.patch or "", updated = f.updated or "", weapons = f.weapons or {"", ""},
                skills = f.skills or {}, roles = f.roles or {}, class_key = f.class}
        end
    end
    return out
end
local function poll_browse()
    local br = state.br
    local done, result, why = Fetch.poll(br.job)
    if done == nil then return end
    br.job, br.loading, br.blocked = nil, false, why == "bot_check" or nil
    if br.blocked then block() end
    if br.reload and not br.blocked then br.reload = nil; state.revision = state.revision + 1; return mod.browse_load() end -- choices changed meanwhile
    br.reload = nil
    if not done then br.error = tostring(result)
    else
        local list, err = C.parse_build_list(result)
        if list then br.entries, br.total_pages, br.page, br.loaded_class = list.entries, list.total_pages, list.page, br.class
        else br.error = err end
    end
    state.revision = state.revision + 1
end
-- What changed in a build since you applied it (nil when never applied or unchanged).
function mod.changes_since_applied(build)
    for _, e in ipairs(mod.history()) do
        if e.id == build.id and e.applied_digest then
            local changes = C.digest_changes(e.applied_digest, C.digest(build))
            if #changes > 0 then return {changes = changes, applied = e.applied, applied_at = e.applied_at} end
            return nil
        end
    end
end
-- Re-reads applied builds one at a time and marks the ones that changed.
function mod.check_updates(silent)
    if state.update_check then if not silent then message("Already checking History for updates...", "info") end; return end
    local queue = {}
    local seen = {}
    local function add(url) if url and not seen[url] then seen[url] = true; queue[#queue + 1] = url end end
    for _, e in ipairs(mod.history()) do if e.applied_digest then add(e.url) end end
    for _, mine in pairs(mod.loadout_builds()) do for _, rec in pairs(type(mine) == "table" and mine or {}) do if type(rec) == "table" then add(rec.url) end end end
    if #queue == 0 then if not silent then message("Nothing to check yet: builds you apply appear in History.", "info") end; return end
    if blocked() then
        if not silent then message("Update checks download from Gameslantern, which only lets web browsers in right now. Try again later.", "warn") end
        return
    end
    state.update_check = {queue = queue, total = #queue, changed = 0, failed = 0, silent = silent}
    if not silent then message("Checking " .. #queue .. " applied build(s) on Gameslantern for updates...", "busy") end
end
local function finish_update_check()
    local check = state.update_check
    state.update_check = nil
    state.revision = state.revision + 1
    if check.silent then
        if check.changed > 0 then
            local text = check.changed .. " of your applied build(s) changed since you applied them. Open the window: Loadouts > Update all."
            if state.kind ~= "busy" then message(text, "warn") end
            if mod.notify then pcall(mod.notify, mod, "Lantern Loadout: " .. text) end
        end
        return
    end
    message("Update check done: " .. check.changed .. " of " .. check.total .. " build(s) changed since you applied them" ..
        (check.failed > 0 and ("; " .. check.failed .. " could not be read") or "") .. ". See History.", check.changed > 0 and "warn" or "ok")
end
local function poll_update_check()
    local check = state.update_check
    if not check.job then
        local url = table.remove(check.queue, 1)
        if not url then return finish_update_check() end
        local ok, job = pcall(Fetch.start, url)
        if not ok then check.failed = check.failed + 1; return end
        check.job = job
        return
    end
    local done, result, why = Fetch.poll(check.job)
    if done == nil then return end
    local source = check.job.source
    check.job = nil
    if why == "bot_check" then
        -- The rest would be blocked too.
        state.update_check = nil; block()
        if not check.silent then message("Update checks download from Gameslantern, which only lets web browsers in right now. Try again later.", "warn") end
        return
    end
    local build = done and C.parse(result, source)
    if not build then check.failed = check.failed + 1; return end
    local list, changed_build = mod.history(), false
    for _, e in ipairs(list) do
        if e.id == build.id and e.applied_digest then
            local changes = C.digest_changes(e.applied_digest, C.digest(build))
            e.update = #changes > 0 and {changes = changes, checked = today(), modified = build.modified} or nil
            e.digest = C.digest(build)
            if #changes > 0 then changed_build = true end
        end
    end
    for _, mine in pairs(mod.loadout_builds()) do
        for _, rec in pairs(type(mine) == "table" and mine or {}) do
            if type(rec) == "table" and rec.id == build.id and #C.digest_changes(rec.digest, C.digest(build)) > 0 then changed_build = true end
        end
    end
    if changed_build then check.changed = check.changed + 1 end
    store_table("history", list)
    pcall(note_latest, build)
    state.revision = state.revision + 1
end
-- LoadoutNames (if installed) names the applied loadout after the build. A name
-- you typed yourself is kept; only empty names or ones Lantern Loadout set change.
local function name_loadout(plan)
    if not setting("name_loadouts", true) then return end
    local names = get_mod and get_mod("LoadoutNames")
    if not (names and type(names.set_loadout_name) == "function" and type(names.get_loadout_name) == "function") then return end
    local ours = mod.get and mod:get("named_loadouts") or {}
    if type(ours) ~= "table" then ours = {} end
    local current = names.get_loadout_name(plan.slot, "")
    if current ~= "" and current ~= ours[tostring(plan.slot)] then return end
    local name = tostring(plan.build.name):sub(1, 50)
    pcall(names.set_loadout_name, plan.slot, name)
    ours[tostring(plan.slot)] = name
    if mod.set then pcall(mod.set, mod, "named_loadouts", ours) end
end
mod.name_loadout = name_loadout
-- Bug-report text without account identifiers or the Windows user path.
function mod.report()
    local plan, build = state.plan or state.last_plan, state.build
    local lines = {"Lantern Loadout " .. mod.VERSION .. " report (" .. today() .. ")"}
    local function add(text) lines[#lines + 1] = tostring(text) end
    local ok_c, c = pcall(A.context)
    local lang_ok, language = pcall(function() return Managers.localization:language() end)
    add("Game language: " .. tostring(lang_ok and language or "?") .. "  |  Class: " .. tostring(ok_c and c.profile.archetype.name or "?") ..
        "  |  Target: " .. tostring(ok_c and c.slot_label or (ok_c and "?" or ("context unavailable: " .. tostring(c)))))
    local amm_ok, amm = pcall(function() return get_mod and get_mod("AutoMaxMastery") end)
    add("Auto Max Mastery: " .. (amm_ok and amm and (amm.max_mastery_for and "bundled/new" or "older standalone") or "not loaded"))
    add("Status [" .. tostring(state.kind) .. "]: " .. tostring(state.status))
    if build then
        add("Build: " .. tostring(build.name) .. "  |  " .. tostring(C.url(build.source) or build.source))
        add("Patch: " .. tostring(build.patch) .. (build.outdated and " (old patch)" or "") .. "  |  Modified: " .. tostring(build.modified))
    end
    if plan then
        add("Review: " .. mod.summary(plan))
        for _, err in ipairs(plan.talent_errors or {}) do add("  talent: " .. err) end
        for _, err in ipairs(plan.stimm_errors or {}) do add("  stimm: " .. err) end
        for _, op in ipairs(plan.operations or {}) do add("  op " .. (op.enabled and "[x] " or "[ ] ") .. tostring(op.label) .. " | " .. (op.points and (op.points .. " mastery points") or C.cost_text(op.costs))) end
        for slot, m in pairs(plan.marks or {}) do add("  mark " .. slot .. ": " .. tostring(m.from) .. " -> " .. tostring(m.to)) end
        for i, w in ipairs(plan.warnings or {}) do if i <= 20 then add("  note: " .. w) end end
    end
    if state.result then
        add("Last apply: " .. (state.result.ok and "ok" or ("stopped: " .. tostring(state.result.error))))
        for _, step in ipairs(state.result.journal and state.result.journal.completed or {}) do add("  done: " .. step) end
    end
    if state.snapshot then add("Snapshot: " .. tostring(state.snapshot)) end
    local text = table.concat(lines, "\n")
    -- Strip the Windows user folder and character ids (snapshot names contain them).
    local appdata = (Mods and Mods.lua and Mods.lua.os or os).getenv("APPDATA")
    if appdata and appdata ~= "" then text = text:gsub(appdata:gsub("%p", "%%%0"), "%%APPDATA%%") end
    text = text:gsub("(LanternLoadout_snapshot_)[%w%-]+(_%d+_%d+)", "%1<character>%2")
    if ok_c and c.character and #tostring(c.character) >= 8 then text = text:gsub(tostring(c.character):gsub("%p", "%%%0"), "<character>") end
    return text
end
function mod.copy_report()
    local text = mod.report()
    local ok = pcall(function() return Clipboard.put(text) end)
    if ok then message("Report copied to the clipboard. Paste it into your Nexus bug report (no account IDs included).", "ok")
    else
        local path = ((Mods and Mods.lua and Mods.lua.os or os).getenv("APPDATA") or ".") .. "\\Fatshark\\Darktide\\LanternLoadout_report.txt"
        local written = pcall(Store.write, path, text)
        message(written and ("Clipboard unavailable; report saved to %APPDATA%\\Fatshark\\Darktide\\LanternLoadout_report.txt") or "Could not copy or save the report.", written and "ok" or "error")
    end
end
function mod.clear_history()
    store_table("history", {})
    message("Build history cleared.", "info")
end
local function notify(text) if not view_open() and mod.notify then pcall(mod.notify, mod, text) end end
local function now() return Application.time_since_launch() end
-- Preset ids are UUIDs; show the position players see in Inventory.
local function loadout(plan) return plan.slot_label or ("loadout " .. tostring(plan.slot)) end
mod.loadout_label = loadout
function mod.invalidate()
    if state.busy then return end
    changed(); message("Selections changed. Review again to refresh costs and consent.", "info")
end
-- Choice edits re-review on their own after a short pause, so cycling weapons
-- or tiers never needs an extra click and never floods the backend.
function mod.request_review()
    if state.busy or not state.build then return end
    changed(); state.review_due = now() + 0.6
    message("Updating review...", "busy")
end

function mod.import_url(text, origin)
    if state.busy then message("Still working on the previous step; wait for it to finish.", "warn"); return end
    local url, err = C.url(text)
    if not url then message(err, "error"); return end
    -- A copied link most likely comes from the page already open in your browser.
    if blocked() then open_in_browser(url, origin == "clipboard"); return true end
    state.fetch_origin = origin
    safely(function()
        changed(); state.build, state.last_plan, state.choices, state.review_due, state.update_notice = nil, nil, {}, nil, nil
        state.match_build, state.chain = nil, nil
        state.fetch = Fetch.start(url); state.busy, state.started = true, nil
        message((origin == "clipboard" and "Found a build link on your clipboard. " or "") ..
            "Downloading the build from Gameslantern... (no game changes)", "busy")
    end)
    if not state.fetch then state.busy = false end
    return state.fetch ~= nil
end
function mod.clipboard_link()
    local ok, text = pcall(function() return Clipboard and Clipboard.get() end)
    if not ok or type(text) ~= "string" or #text > 4096 then return nil end
    return (C.url(text)), C.saved_page_path(text)
end
-- Called when the window opens: a freshly copied link (or saved page's path) imports by itself.
function mod.on_view_opened()
    mod.browse_follow_character()
    state.br.owned = nil -- read your weapons again: you may have bought or sold some
    state.scan_at = 0 -- look for a page saved in the browser right away
    if state.busy or not setting("clipboard_import", true) then return nil end
    local link, page = mod.clipboard_link()
    local id = C.build_id(link)
    -- Each copied link is tried once automatically; failures need a manual retry.
    if link and id ~= (state.build and state.build.id) and id ~= state.clipboard_attempt then
        state.clipboard_attempt = id
        mod.import_url(link, "clipboard")
    elseif page and page ~= state.clipboard_attempt then
        state.clipboard_attempt = page
        mod.import_file(page)
    end
    return link
end

local function slot_summary(plan, slot)
    local selected = plan.items[slot]
    if state.choices[slot] == false then return "kept" end
    if not plan.targets or not plan.targets[slot] then return nil end
    if not selected then return plan.purchases and plan.purchases[slot] and "buy at Brunt's" or "not owned" end
    if selected.match_kind == "other" then return "your choice" end
    return selected.match_kind == "family" and "same family" or "exact"
end
function mod.summary(plan)
    local parts = {}
    for _, slot in ipairs(A.slots) do
        local s = slot_summary(plan, slot)
        if s then
            local change = plan.marks and plan.marks[slot]
            parts[#parts + 1] = (slot == "slot_primary" and "melee " or "ranged ") .. s .. (change and (" (mark -> " .. tostring(change.to) .. ")") or "")
        end
    end
    local wanted, found = 0, 0
    for slot in pairs(plan.curio_targets or {}) do
        wanted = wanted + 1
        if plan.items[slot] then found = found + 1 end
    end
    if wanted > 0 then parts[#parts + 1] = "curios " .. found .. "/" .. wanted end
    if plan.apply_talents then
        parts[#parts + 1] = plan.talent_valid and ("talents " .. plan.points .. "/" .. plan.budget) or "talents BLOCKED"
    else parts[#parts + 1] = "talents kept" end
    return table.concat(parts, ", ")
end
-- What Match perks & blessings would do for the reviewed build, read in the
-- background (no spending): shown on Overview before you press Match.
local function match_summary(plan)
    local s = {refines = 0, blessings = 0, unlocks = 0, points = 0, buys = 0, marks = 0, costs = {}, skipped = 0, blocked = 0}
    for _, op in ipairs(plan.operations or {}) do
        if op.enabled then
            if op.recipe == "replace_perk" then s.refines = s.refines + 1
            elseif op.recipe == "replace_trait" then s.blessings = s.blessings + 1
            elseif op.recipe == "unlock_blessing" then s.unlocks, s.points = s.unlocks + 1, s.points + (op.points or 0)
            elseif op.recipe == "purchase" then s.buys = s.buys + 1 end
            for k, n in pairs(op.costs or {}) do s.costs[k] = (s.costs[k] or 0) + n end
        elseif not op.optional then s.skipped = s.skipped + 1 end
    end
    for _ in pairs(plan.marks or {}) do s.marks = s.marks + 1 end
    for _ in pairs(plan.mastery_needs or {}) do s.blocked = s.blocked + 1 end
    for _, w in ipairs(plan.warnings or {}) do
        if w:find("isn't bought in this weapon's Mastery", 1, true) or w:find("not owned and not sold", 1, true) then s.blocked = s.blocked + 1 end
    end
    s.currency_names = plan.currency_names
    return s
end
mod.match_summary = match_summary
local function start_match_preview(plan)
    if not setting("match_preview", true) or plan.match_build or not state.build then return end
    local generation = state.generation
    state.match_preview = {plan = plan, loading = true}
    -- Read-only and lighter than a review: same inventory, no curios or shops (Match changes neither).
    local ok, promise = pcall(A.review, C.copy(state.build), C.copy(state.review_choices or state.choices), plan.apply_talents,
        {match_build = true, curios = false, shops = false, reuse_inventory = true})
    if not ok then state.match_preview = {plan = plan, error = plain(promise)}; return end
    promise:next(function(preview)
        if generation ~= state.generation or not state.match_preview or state.match_preview.plan ~= plan then return end
        state.match_preview = {plan = plan, summary = match_summary(preview)}
        state.revision = state.revision + 1
    end):catch(function(err)
        if state.match_preview and state.match_preview.plan == plan then state.match_preview = {plan = plan, error = plain(err)} end
        state.revision = state.revision + 1
    end)
end
-- Talents only: the build's talents and Stimm Lab; weapons and curios stay.
local KEEP_SLOTS = {"slot_primary", "slot_secondary", "slot_attachment_1", "slot_attachment_2", "slot_attachment_3"}
local function review_choices()
    if not state.talents_only then return state.choices end
    local choices = C.copy(state.choices)
    for _, slot in ipairs(KEEP_SLOTS) do choices[slot] = false end
    return choices
end
function mod.review(auto)
    if state.busy then return end
    state.review_due = nil
    local ok = safely(function()
        assert(state.build, "Import a build first.")
        changed(); state.busy = true
        local generation = state.generation
        message("Checking your inventory, talents" .. (setting("crafting_enabled", false) and ", crafting prices" or "") .. " and resources...", "busy")
        state.started = now()
        state.review_choices = review_choices()
        state.match_preview = nil
        local promise = A.review(state.build, state.review_choices, state.apply_talents,
            {match_build = state.match_build, curios = setting("import_curios", true) and not state.talents_only})
        promise:next(function(plan)
            if generation ~= state.generation then return end
            state.plan, state.last_plan, state.busy, state.started = plan, plan, false, nil
            state.revision = state.revision + 1
            local blocked = plan.apply_talents and not plan.talent_valid
            local summary = mod.summary(plan)
            local q = Transaction.quote(plan, C)
            local chain = state.chain; state.chain = nil
            if not plan.match_build and not state.talents_only then start_match_preview(plan) end
            if blocked then
                message("Review done (" .. summary .. "). The talent tree doesn't fit your current game; see Talents, or choose Weapons only on Overview.", "warn")
            elseif chain == "spend" and #q.operations > 0 then
                message("Planned " .. #q.operations .. " crafting step(s) to match the build. Confirm the cost to continue.", "ok")
                mod.confirm_spending(true)
            elseif chain == "spend" and next(plan.marks or {}) then
                -- A mark change is free: no spending approval, straight to the Apply dialog.
                message("Planned the mark change; nothing needs crafting. Confirm to apply to " .. loadout(plan) .. ".", "ok")
                state.pending_apply = true
            elseif chain == "spend" then
                local skipped = 0
                for _, op in ipairs(plan.operations) do if not op.enabled then skipped = skipped + 1 end end
                if skipped > 0 then
                    message("Nothing affordable to craft: see Crafting and Notes. You can still apply to " .. loadout(plan) .. " as is.", "warn")
                else
                    message("No crafting needed for the perks and blessings you can get (see Notes for anything missing). Apply to overwrite " .. loadout(plan) .. ".", "ok")
                end
            else
                message("Ready: " .. summary .. ". " .. (#q.operations > 0 and "Approve spending, then apply" or "Apply") ..
                    " to overwrite " .. loadout(plan) .. ".", "ok")
            end
        end):catch(function(err)
            if generation ~= state.generation then return end
            state.busy, state.started = false, nil; message("Review failed: " .. plain(err), "error")
        end)
    end)
    -- A synchronous exception occurs before a promise exists.
    if not ok then
        state.busy, state.started = false, nil
        if auto then message("Imported " .. state.build.name .. ". " .. state.status .. " Then press Review.", "warn") end
    end
end
-- Auto Max Mastery ships in this package as its own DMF mod (or as a standalone
-- install). Lantern Loadout only hands it a weapon family and follows its state.
local function amm()
    local m = get_mod and get_mod("AutoMaxMastery")
    return m and type(m.max_mastery_for) == "function" and m or nil
end
mod.mastery_tool = amm
local function mastery_busy()
    local m = amm()
    if not m or type(m.family_state) ~= "function" then return false end
    local ok, s = pcall(m.family_state, nil)
    return ok and s and s.busy or false
end
mod.mastery_busy = mastery_busy
local function assert_no_mastery_run()
    assert(not mastery_busy(), "Auto Max Mastery is running and holds the crafting lock. Pause it or wait for it to finish.")
end
-- First family whose mastery blocks part of the build, plus Auto Max Mastery's state for it.
function mod.mastery_status()
    local plan = state.plan or state.last_plan
    local need
    for _, n in pairs(plan and plan.mastery_needs or {}) do
        if not need or tostring(n.pattern) < tostring(need.pattern) then need = n end
    end
    local m = amm()
    local pattern = state.mastery_pattern or (need and need.pattern)
    local family
    if m and pattern and type(m.family_state) == "function" then
        local ok, value = pcall(m.family_state, pattern)
        family = ok and value or nil
    end
    return {need = need, pattern = pattern, available = m ~= nil, family = family}
end
-- First press previews (no spending); the second press on that preview starts
-- the run; pressing during a run pauses it. Same consent as Auto Max Mastery's hotkey.
function mod.max_mastery(pattern)
    local m = amm()
    if not m then
        local old = get_mod and get_mod("AutoMaxMastery")
        message(old and "An older standalone Auto Max Mastery is installed and loads instead of the bundled one. Remove its folder (or disable it in Vortex) and restart."
            or "Auto Max Mastery isn't loaded. Enable it in Mod Options (it ships with Lantern Loadout).", "error")
        return
    end
    if state.mq and state.mq.phase then message("The Mastery tab is working through its list. Stop it there first.", "warn"); return end
    local status = mod.mastery_status()
    pattern = pattern or status.pattern
    if not pattern then message("Nothing in this build is blocked by weapon mastery.", "info"); return end
    state.mastery_pattern = pattern
    m.run_finished_listener = function(info)
        if info.pattern ~= state.mastery_pattern then return end
        state.mastery_pattern = nil
        state.revision = state.revision + 1
        if info.completed and state.build then
            -- Marks, perk tiers and power caps may have unlocked: plan again in match mode.
            state.match_build = true
            mod.request_review()
            message("Weapon mastery maxed. Planning the build again with what it unlocked...", "busy")
        else
            message("Mastery run stopped: " .. plain(info.message or "") .. " See /amm status for details.", "warn")
        end
    end
    local ok, err = pcall(m.max_mastery_for, pattern)
    if not ok then message(plain(err), "error") end
    state.revision = state.revision + 1
end
-- One click: plan the build's exact perks (tier IV) and blessings (tier read
-- from the page), then walk through spending approval and the Apply dialog.
function mod.match_build()
    if state.busy then return end
    if not state.build then message("Import a build first.", "warn"); return end
    if mastery_busy() then message("Auto Max Mastery is running; plan again when it finishes.", "warn"); return end
    state.match_build, state.chain = true, "spend"
    mod.review()
end
-- tier: 1-4 or 0 for "any"; without it, the tier steps ? -> I -> ... -> IV -> ?.
function mod.set_tier(weapon, field, index, tier)
    if state.busy then return end
    local plan = state.plan or state.last_plan
    -- After a review, targets are keyed by the slot each weapon actually fits.
    local target = plan and plan.targets and plan.targets[A.slots[weapon]] or (not (plan and plan.targets) and state.build and state.build.weapons[weapon])
    local request = target and target[field][index]
    if not request then return end
    if tier then request.tier = tier > 0 and tier or nil
    else request.tier = request.tier and request.tier < 4 and request.tier + 1 or (not request.tier and 1 or nil) end
    mod.request_review()
end
function mod.choose(slot, id)
    if state.busy then return end
    state.choices[slot] = id; state.talents_only = nil; mod.request_review()
end
-- Modes: Talents + weapons, Weapons only, Talents only.
function mod.set_talent_mode(apply_talents, talents_only)
    talents_only = talents_only and apply_talents and true or nil
    if state.busy or (state.apply_talents == apply_talents and state.talents_only == talents_only) then return end
    state.apply_talents, state.talents_only = apply_talents, talents_only; mod.request_review()
end
local function total(plan)
    local sum = {}
    for _, op in ipairs(plan.operations) do if op.enabled then for k, n in pairs(op.costs) do sum[k] = (sum[k] or 0) + n end end end
    return sum
end
mod.total_cost = total
function mod.toggle_operation(index)
    if state.busy or not state.plan then return end
    local op = state.plan.operations[index]
    if op then
        op.enabled = not op.enabled; state.consent = {}; state.revision = state.revision + 1
        -- A blessing unlock and the blessing swap that needs it go together.
        for i, other in ipairs(state.plan.operations) do
            if other ~= op and other.gear_id == op.gear_id and other.id == op.id and other.tier == op.tier
                and ((op.recipe == "unlock_blessing" and other.recipe == "replace_trait" and i > index)
                or (op.recipe == "replace_trait" and other.recipe == "unlock_blessing" and i < index)) then
                other.enabled = op.enabled
            end
        end
        message("Crafting selection changed; previous spending approval was cleared.", "info")
    end
end
-- Step tracker data for the view; cached per revision to avoid per-frame work.
local progress_cache = {}
function mod.progress()
    if progress_cache.revision == state.revision and progress_cache.plan == state.plan then return progress_cache.value end
    local plan, value = state.plan, {}
    value.imported = state.build ~= nil
    value.reviewed = plan ~= nil
    if plan then
        local q = Transaction.quote(plan, C)
        value.operations = #q.operations
        value.needs_spend = #q.operations > 0
        value.spend_ok = value.needs_spend and C.equal(state.consent.spending, q) or false
        value.blocked = plan.apply_talents and not plan.talent_valid
        value.can_apply = not value.blocked and (not value.needs_spend or value.spend_ok)
        value.mastery_needed = next(plan.mastery_needs or {}) ~= nil
    end
    value.applied = state.result and state.result.ok or false
    progress_cache.revision, progress_cache.plan, progress_cache.value = state.revision, state.plan, value
    return value
end
local function popup(title, body, action)
    -- With the window open: its own dialog (see mod.confirm_choice). Otherwise the game's popup.
    if view_open() then
        state.confirm = {title = title, body = body, action = action}
        state.revision = state.revision + 1
        return
    end
    Managers.event:trigger("event_show_ui_popup", {
        title_text_unlocalized = title, description_text_unlocalized = body,
        options = {
            {text = "Confirm", no_localization = true, close_on_pressed = true, callback = function()
                safely(function() assert(not state.busy, "An operation is already in progress; wait until it settles."); action() end)
            end},
            {text = "loc_popup_button_cancel", hotkey = "back", close_on_pressed = true},
        },
    })
end

function mod.confirm_choice(ok)
    local c = state.confirm
    state.confirm = nil
    state.revision = state.revision + 1
    if ok and c then safely(function() assert(not state.busy, "An operation is already in progress; wait until it settles."); c.action() end) end
end

-- Mastery tab: pick weapon families and let Auto Max Mastery max them one after
-- another. Previews only read. One confirmation covers the listed runs; every
-- run is still bounded by Auto Max Mastery's own per-run limits and checks.
state.mq = {selected = {}, estimates = {}, done = {}}
local MQ_TIMEOUT = 60
local function mq_touch() state.revision = state.revision + 1 end
local function num(n)
    local s = tostring(math.floor((tonumber(n) or 0) + 0.5))
    return (s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""):gsub("^%-,", "-"))
end
local function families(count) return count .. (count == 1 and " weapon family" or " weapon families") end
local function mq_family(pattern) for _, f in ipairs(state.mq.families or {}) do if f.pattern == pattern then return f end end end
local function mq_caps()
    local m = amm()
    local ok, caps = pcall(function() return m.run_caps() end)
    return ok and type(caps) == "table" and caps or nil
end
-- Unfinished Auto Max Mastery run that holds weapons; only its family can run until it is resumed or forgotten.
function mod.mastery_saved()
    local m = amm()
    if not (m and type(m.saved_run) == "function") then return nil end
    local ok, saved = pcall(m.saved_run)
    return ok and type(saved) == "table" and saved or nil
end
local function mq_selectable(f, saved)
    if not (f ~= nil and f.unlocked and (f.remaining or 0) > 0) then return false end
    if saved == nil then saved = mod.mastery_saved() or false end
    return not saved or (saved.pattern == f.pattern and saved.same_character)
end
-- Typical cost (middle rolls) and the most a run can cost (extreme rolls, capped by the run limits).
local function mq_estimate(b)
    local caps = mq_caps() or {}
    local typical = b.typical or math.ceil((b.low + b.high) / 2)
    local credits = b.typical_credits or math.floor((b.low_credits + b.high_credits) / 2)
    local plasteel = b.typical_plasteel or math.floor((b.low_plasteel + b.high_plasteel) / 2)
    local function cap(v, limit) return limit and math.min(v, limit) or v end
    return {weapons = cap(typical, caps.weapons), credits = cap(credits, caps.credits), plasteel = cap(plasteel, caps.plasteel),
        max_weapons = cap(b.high, caps.weapons), max_credits = cap(b.high_credits, caps.credits), max_plasteel = cap(b.high_plasteel, caps.plasteel),
        min_weapons = b.low, limited = (caps.weapons and typical > caps.weapons) or (caps.credits and credits > caps.credits) or false}
end
local function estimate_line(b)
    local e = mq_estimate(b)
    return string.format("About %s weapons, %s Dockets, %s Plasteel  (%s-%s weapons, at most %s Dockets)%s", num(e.weapons), num(e.credits), num(e.plasteel),
        num(e.min_weapons), num(e.max_weapons), num(e.max_credits), e.limited and "  - may hit your run limit" or "")
end
local function mq_selected_list()
    local out = {}
    for _, f in ipairs(state.mq.families or {}) do if state.mq.selected[f.pattern] then out[#out + 1] = f.pattern end end
    return out
end
-- Ready to start: something selected and every selected family has a fresh estimate.
function mod.mastery_ready()
    local list = mq_selected_list()
    if #list == 0 then return false, list end
    for _, pattern in ipairs(list) do
        local e = state.mq.estimates[pattern]
        if not (e and e.bounds) then return false, list end
    end
    return true, list
end
function mod.mastery_refresh()
    local q = state.mq
    if q.loading or q.phase then return end
    q.loading, q.error = true, nil; mq_touch()
    local ok, promise = pcall(A.mastery_families)
    if not ok then q.loading, q.error = false, plain(promise); mq_touch(); return end
    promise:next(function(list)
        q.loading, q.families = false, list
        for pattern in pairs(q.selected) do if not mq_selectable(mq_family(pattern)) then q.selected[pattern] = nil end end
        mq_touch()
    end):catch(function(err) q.loading, q.error = false, plain(err); mq_touch() end)
end
function mod.mastery_toggle(pattern)
    local q = state.mq
    if q.phase or not mq_selectable(mq_family(pattern)) then return end
    q.selected[pattern] = not q.selected[pattern] or nil
    mq_touch()
end
function mod.mastery_select_all(on)
    local q = state.mq
    if q.phase then return end
    q.selected = {}
    local saved = on and (mod.mastery_saved() or false)
    if on then for _, f in ipairs(q.families or {}) do if mq_selectable(f, saved) then q.selected[f.pattern] = true end end end
    mq_touch()
end
local function mq_begin(phase)
    local q, m = state.mq, amm()
    if q.phase then return false end
    if not (m and type(m.preview_info) == "function") then
        message("Auto Max Mastery isn't loaded (or an older standalone copy loads instead). Enable the bundled one in Mod Options.", "error"); return false
    end
    if mastery_busy() or state.mastery_pattern then message("Auto Max Mastery is already working. Let it finish or pause it first.", "warn"); return false end
    local list = mq_selected_list()
    if #list == 0 then message("Select at least one weapon family first.", "warn"); return false end
    local saved = mod.mastery_saved()
    if saved and (#list > 1 or list[1] ~= saved.pattern or not saved.same_character) then
        message("Finish or forget the unfinished " .. tostring(saved.name or "mastery") .. " run first (buttons at the top of the Mastery tab).", "warn"); return false
    end
    q.phase, q.queue, q.current, q.total = phase, list, nil, #list
    m.run_finished_listener = function(info)
        local current = state.mq.current
        if state.mq.phase == "run" and current and info.pattern == current.pattern then current.finished = info end
    end
    mq_touch()
    return true
end
function mod.mastery_preview()
    if not mq_begin("estimate") then return end
    for _, pattern in ipairs(state.mq.queue) do state.mq.estimates[pattern] = nil end
    message("Previewing " .. families(state.mq.total) .. " (reads only; nothing is bought)...", "busy")
end
function mod.mastery_start()
    local q, m = state.mq, amm()
    if q.phase then return end
    local ready, list = mod.mastery_ready()
    if not ready then
        message(#list == 0 and "Select at least one weapon family first." or "Press Preview costs first, so you can see what the selected families cost.", "warn"); return
    end
    local lines, credits, plasteel, most = {}, 0, 0, 0
    for _, pattern in ipairs(list) do
        local f, b = mq_family(pattern), q.estimates[pattern].bounds
        local e = mq_estimate(b)
        credits, plasteel, most = credits + e.credits, plasteel + e.plasteel, most + e.max_credits
        lines[#lines + 1] = f.name .. " (level " .. f.level .. "/" .. f.max_level .. "): " .. estimate_line(b)
    end
    lines[#lines + 1] = "\nTypical total: " .. num(credits) .. " Dockets, " .. num(plasteel) .. " Plasteel. Unlucky rolls cost more, never above " ..
        num(most) .. " Dockets in total."
    local caps = mq_caps()
    if caps then
        lines[#lines + 1] = "Each family is its own Auto Max Mastery run and never goes above your per-run limits: " .. num(caps.credits) .. " Dockets, " ..
            num(caps.plasteel) .. " Plasteel, " .. num(caps.weapons) .. " weapons (Mod Options > Auto Max Mastery)."
    end
    lines[#lines + 1] = "Only grey weapons the run buys are upgraded and sacrificed; your own weapons are never touched. Stay in the Mourningstar. Stop on the Mastery tab pauses after the current request."
    popup("Max mastery for " .. families(#list), table.concat(lines, "\n"), function()
        assert(C.equal(list, mq_selected_list()) and mod.mastery_ready(), "The selection or its preview changed; confirm again.")
        if mq_begin("run") then
            q.approved, q.done = {}, {}
            for _, pattern in ipairs(list) do q.approved[pattern] = q.estimates[pattern].bounds end
            message("Maxing mastery for " .. families(#list) .. ", one after another. Stay in the Mourningstar.", "busy")
        end
    end)
end
function mod.mastery_stop()
    local q, m = state.mq, amm()
    if not q.phase then return end
    local phase = q.phase
    q.phase, q.queue, q.current = nil, nil, nil
    if m then
        local ok, s = pcall(m.family_state, nil)
        if phase == "run" and ok and type(s) == "table" and s.busy then pcall(m.toggle_run) else pcall(m.cancel_preview) end
    end
    message(phase == "run" and "Stopping after Auto Max Mastery's current request settles. Families already maxed stay maxed."
        or "Preview stopped.", "info")
    mq_touch()
end
local function mq_halt(text, kind)
    local q, m = state.mq, amm()
    if m then pcall(m.cancel_preview) end
    q.phase, q.queue, q.current = nil, nil, nil
    message(text, kind or "warn"); notify("Lantern Loadout: " .. text)
    mq_touch()
end
local function poll_mastery_queue()
    local q, m = state.mq, amm()
    if not m then return mq_halt("Auto Max Mastery was unloaded; the mastery list stopped.", "error") end
    local current = q.current
    if not current then
        local pattern = table.remove(q.queue, 1)
        if not pattern then
            local phase = q.phase
            q.phase = nil; mq_touch()
            if phase == "estimate" then
                local ready = mod.mastery_ready()
                message(ready and "Preview done. Check the costs, then press Max mastery." or "Preview done. Some families can't be maxed right now; see their rows.", ready and "ok" or "warn")
            else
                local maxed = 0
                for _, result in pairs(q.done) do if result == "maxed" then maxed = maxed + 1 end end
                message("Mastery list finished: " .. maxed .. " of " .. families(q.total) .. " maxed.", "ok")
                notify("Lantern Loadout: mastery list finished (" .. maxed .. " of " .. q.total .. " maxed).")
                q.selected = {}
                mod.mastery_refresh()
            end
            return
        end
        q.current = {pattern = pattern, started = now(), step = "preview"}
        local ok, started, reason = pcall(m.max_mastery_for, pattern)
        if not ok or started == false then
            local text = plain(ok and (reason or "Auto Max Mastery refused the preview.") or started)
            if q.phase == "run" then return mq_halt(tostring(mq_family(pattern) and mq_family(pattern).name or pattern) .. ": " .. text) end
            q.estimates[pattern], q.current = {error = text}, nil
        end
        mq_touch(); return
    end
    local name = (mq_family(current.pattern) or {}).name or current.pattern
    if current.step == "preview" then
        local info = m.preview_info(current.pattern)
        if info and info.loading then
            if now() - current.started > MQ_TIMEOUT then
                if q.phase == "run" then return mq_halt(name .. ": the preview did not finish in " .. MQ_TIMEOUT .. " seconds.") end
                pcall(m.cancel_preview); q.estimates[current.pattern], q.current = {error = "Preview timed out."}, nil; mq_touch()
            end
            return
        end
        local problem = not info and "Preview failed; /amm status shows why." or info.block_reason or (not info.bounds and "No cost estimate available.")
        if q.phase == "estimate" then
            pcall(m.cancel_preview)
            q.estimates[current.pattern] = problem and {error = plain(problem)} or {bounds = info.bounds, price = info.price}
            q.current = nil; mq_touch(); return
        end
        if problem then
            pcall(m.cancel_preview)
            q.done[current.pattern], q.current = "skipped", nil
            q.estimates[current.pattern] = {error = plain(problem)}
            mq_touch(); return
        end
        local approved = q.approved and q.approved[current.pattern]
        if approved and info.bounds.high_credits > approved.high_credits * 1.2 + 5000 then
            return mq_halt(name .. " now costs up to " .. num(info.bounds.high_credits) .. " Dockets (previewed: " .. num(approved.high_credits) .. "). Preview again before continuing.")
        end
        if not info.ready then return mq_halt(name .. ": the preview went stale before the run could start. Press Max mastery again.") end
        -- Same two-step consent as Auto Max Mastery's hotkey: this second call starts the fresh preview.
        local ok, started, reason = pcall(m.max_mastery_for, current.pattern)
        if not ok or started == false then return mq_halt(name .. ": " .. plain(ok and (reason or "the run did not start.") or started)) end
        local state_ok, s = pcall(m.family_state, current.pattern)
        if not (state_ok and type(s) == "table" and s.running) then return mq_halt(name .. ": the run did not start; /amm status shows why.") end
        current.step, current.started = "run", now()
        message("Maxing " .. name .. " (" .. (q.total - #q.queue) .. " of " .. q.total .. ")...", "busy")
        mq_touch(); return
    end
    if current.finished then
        local result = current.finished
        q.current = nil
        if result.completed then q.done[current.pattern] = "maxed"; q.estimates[current.pattern] = nil; mq_touch()
        else return mq_halt(name .. " stopped: " .. plain(result.message or "") .. " The rest of the list was not started.") end
        return
    end
    local ok, s = pcall(m.family_state, current.pattern)
    if ok and type(s) == "table" and not s.busy and now() - current.started > 3 then
        return mq_halt(name .. ": Auto Max Mastery stopped without a result; /amm status shows why.")
    end
end
-- Rows for the Mastery tab: name, level and what is happening to each family.
function mod.mastery_rows()
    local q, m, rows = state.mq, amm(), {}
    local saved = mod.mastery_saved()
    for _, f in ipairs(q.families or {}) do
        local row = {pattern = f.pattern, name = f.name, kind = f.kind, selected = q.selected[f.pattern] == true,
            selectable = mq_selectable(f, saved or false) and not q.phase, level = "Level " .. tostring(f.level) .. " / " .. tostring(f.max_level)}
        local e, current = q.estimates[f.pattern], q.current
        if saved and saved.pattern == f.pattern and not (current and current.pattern == f.pattern) and not q.done[f.pattern] then
            row.detail = "Unfinished run: " .. saved.held .. " bought weapon(s) waiting" .. (saved.same_character and ". Resume or forget it above." or " (started on another character).")
            row.tone = "gold"
        elseif not f.unlocked then row.detail, row.tone = "Unlocks at character level " .. tostring(f.unlock_level or "?"), "dim"
        elseif (f.remaining or 0) <= 0 or q.done[f.pattern] == "maxed" then row.detail, row.tone = "Mastery maxed", "ok"
        elseif current and current.pattern == f.pattern then
            local ok, s = pcall(m.family_state, f.pattern)
            local model = ok and type(s) == "table" and s.model or {}
            row.detail = current.step == "run" and (tostring(model.stage or "Running") .. ((model.xp and model.xp ~= "") and ("  |  " .. model.xp) or ""))
                or "Reading preview (no spending)..."
            row.tone = "gold"
        elseif e and e.error then row.detail, row.tone = e.error, "warn"
        elseif e and e.bounds then row.detail, row.tone = estimate_line(e.bounds), "text"
        else row.detail, row.tone = num(f.remaining) .. " XP to max", "muted" end
        rows[#rows + 1] = row
    end
    return rows
end
function mod.mastery_summary()
    local q = state.mq
    if q.loading then return "Reading weapon mastery...", "busy" end
    if q.error then return "Could not read weapon mastery: " .. q.error, "error" end
    if q.phase == "run" then return "Running " .. (q.total - #(q.queue or {})) .. " of " .. q.total .. ". Stop pauses after the current request.", "gold" end
    if q.phase == "estimate" then return "Previewing " .. (q.total - #(q.queue or {})) .. " of " .. q.total .. " (no spending)...", "busy" end
    local list = mq_selected_list()
    if #list == 0 then return "Select the weapon families you want to max.", "muted" end
    local credits, missing = 0, 0
    for _, pattern in ipairs(list) do
        local e = q.estimates[pattern]
        if e and e.bounds then credits = credits + mq_estimate(e.bounds).credits else missing = missing + 1 end
    end
    if missing > 0 then return families(#list) .. " selected. Preview costs next (reads only).", "text" end
    return families(#list) .. " selected: about " .. num(credits) .. " Dockets in total.", "text"
end
function mod.mastery_resume()
    local saved, q = mod.mastery_saved(), state.mq
    if not saved or q.phase then return end
    if not saved.same_character then message("That run was started on another character. Switch to it to resume, or forget the run.", "warn"); return end
    q.selected = {[saved.pattern] = true}
    mod.mastery_preview()
end
function mod.mastery_forget()
    local saved, m = mod.mastery_saved(), amm()
    if not saved or state.mq.phase then return end
    popup("Forget the unfinished run?", "Auto Max Mastery forgets its unfinished " .. tostring(saved.name or "mastery") .. " run. The " .. saved.held ..
        " weapon(s) it bought stay in your inventory; you can sacrifice them at Hadron yourself. Nothing is bought, sold or sacrificed.", function()
        local ok, reason = m.forget_saved_run()
        if ok then message("Unfinished run forgotten. Every weapon family can be ticked again.", "ok") else message(plain(reason or "Could not forget the run."), "warn") end
        mq_touch()
    end)
end
-- Hotkey: opens the window on the Mastery tab (or closes it when already there).
function mod.open_mastery()
    if not Managers.ui then return end
    if mod.typing and view_open() then return end
    local view = view_open() and Managers.ui.view_instance and Managers.ui:view_instance(VIEW)
    if view then
        if view._tab == "mastery" then Managers.ui:close_view(VIEW) else view._tab, view._page = "mastery", 1 end
        return
    end
    state.open_tab = "mastery"
    mod.toggle()
    if not view_open() then state.open_tab = nil end
end
-- Applies the build to a fresh loadout instead of overwriting the selected one.
function mod.new_loadout()
    if state.busy then return end
    safely(function()
        local c = A.context()
        assert(A.loadout_count() < A.max_loadouts(), "All " .. A.max_loadouts() .. " loadouts are in use. Delete one in Inventory first.")
        popup("Create a new loadout?", "Creates Loadout " .. (A.loadout_count() + 1) .. " as a copy of " .. tostring(c.slot_label) ..
            " and selects it.\nApply then fills the new loadout; " .. tostring(c.slot_label) .. " stays exactly as it is.", function()
            local _, label = A.create_loadout()
            changed()
            message(label .. " created and selected. Reviewing the build for it...", "busy")
            if state.build then mod.review() end
        end)
    end)
end
-- then_apply chains straight into the Apply confirmation after approval.
function mod.confirm_spending(then_apply)
    if state.busy then return end
    safely(function()
        local plan = assert(state.plan, "Review first.")
        A.guard(plan)
        assert_no_mastery_run()
        local sum = total(plan)
        assert(C.affordable(sum, plan.wallet), "Selected changes exceed the displayed balances. Deselect operations or refresh the review.")
        local q = Transaction.quote(plan, C)
        local lines = {"Spend only for these checked operations:", ""}
        for _, op in ipairs(plan.operations) do
            if op.enabled then lines[#lines + 1] = op.label .. "\nCost: " .. (op.points and (op.points .. " mastery points (earned by weapon mastery, no currency)") or C.cost_text(op.costs)) end
        end
        assert(#q.operations > 0, "No crafting changes selected. Apply can proceed without spending approval.")
        lines[#lines + 1] = "\nTotal: " .. C.cost_text(sum) .. "\nAvailable: " .. C.cost_text(plan.wallet)
        if then_apply == true then lines[#lines + 1] = "\nNext you'll be asked to confirm applying the build to " .. loadout(plan) .. "." end
        lines[#lines + 1] = "\nCrafting changes and spent resources cannot be restored by a loadout snapshot. No purchasing, selling, dismantling, or sacrificing is included."
        popup("Approve crafting expenditure", table.concat(lines, "\n"), function()
            assert(state.plan == plan and C.equal(q, Transaction.quote(plan, C)), "Quote changed; approve the new review.")
            A.guard(plan); state.consent.spending = C.copy(q); state.revision = state.revision + 1
            message("Spending approved for the exact checked quote. Apply still asks before overwriting the loadout.", "ok")
            -- Opened on the next frame so the closing popup doesn't swallow it.
            if then_apply == true then state.pending_apply = true end
        end)
    end)
end
local function execute(plan)
    state.log = {}
    local promise = Transaction.run(plan, state.consent, A, Store, function(text, journal)
        message("Applying: " .. text, "busy"); state.log = C.copy(journal.completed); state.snapshot = journal.snapshot
        state.started = now()
    end)
    state.busy, state.started = true, now()
    promise:next(function(result)
        state.busy, state.started, state.consent = false, nil, {}
        state.result, state.plan = result, nil
        state.snapshot = result.snapshot
        state.revision = state.revision + 1
        if result.ok then
            message("Done! " .. plan.build.name .. " is on " .. loadout(plan) .. " (verified with the server). A snapshot was saved; Restore puts back the old weapons and talents.", "ok")
            notify("Lantern Loadout: " .. plan.build.name .. " applied to " .. loadout(plan) .. ".")
            pcall(name_loadout, plan)
            pcall(record_loadout, plan)
            state.loadout_hint = nil
            mod.record_history(plan.build, loadout(plan))
            if state.update_queue then mod.update_next() end
        else
            state.update_queue = nil
            local at = result.journal.pending and (" at \"" .. tostring(result.journal.pending) .. "\"") or ""
            message("Stopped" .. at .. ": " .. plain(result.error) .. ". " .. #result.journal.completed .. " steps completed. Check your loadout; Restore can put back weapons and talents (not spent resources).", "error")
            -- Also in the game log (console_logs), for bug reports.
            pcall(mod.info, mod, "Apply stopped" .. at .. ": " .. tostring(result.error))
        end
    end):catch(function(err)
        state.busy, state.started, state.consent = false, nil, {}
        message("Unexpected failure while applying; check your loadout before retrying: " .. plain(err), "error")
    end)
end
function mod.apply()
    if state.busy then return end
    safely(function()
        local plan = assert(state.plan, "Review first.")
        A.guard(plan)
        assert_no_mastery_run()
        assert(not plan.apply_talents or plan.talent_valid, "The talent tree doesn't fit your current game. Choose Weapons only on Overview, or pick a current build.")
        local q = Transaction.quote(plan, C)
        assert(#q.operations == 0 or C.equal(state.consent.spending, q), "Approve spending for the current quote first, or untick all crafting operations.")
        local details = {"Overwrite " .. loadout(plan):upper() .. " (the one selected in Inventory)", "Build: " .. plan.build.name,
            "Items to equip: " .. C.count(plan.selections),
            plan.apply_talents and ("Replace main talent tree: " .. plan.points .. "/" .. plan.budget .. " points") or "Keep current talents",
            "Crafting changes: " .. #q.operations .. "; total: " .. C.cost_text(total(plan)),
            "Notes: " .. #plan.warnings,
            "\nA snapshot is saved first. Restore can bring back the old weapons and talents, but not crafting or spent resources.",
            "\nNo new loadout is created."}
        if plan.apply_talents and plan.specialization then
            table.insert(details, 5, "Replace Stimm Lab: " .. tostring(plan.stimm_points) .. "/" .. tostring(plan.stimm_budget) .. " points")
        end
        for _, slot in ipairs(A.slots) do
            local selected = plan.items[slot]
            local before = plan.current[slot]
            details[#details + 1] = "\n" .. (slot == "slot_primary" and "Melee" or "Ranged") .. ": " ..
                (before and before.name or "current weapon") .. " -> " ..
                (selected and (selected.display.name .. " (..." .. tostring(selected.id):sub(-8) .. ")") or "keep current")
            local purchase = plan.purchases and plan.purchases[slot]
            if purchase and not selected then
                details[#details] = details[#details]:gsub("keep current$", "buy " .. purchase.name .. " at Brunt's Armoury (grey) and equip it")
            end
            local change = plan.marks and plan.marks[slot]
            if change then
                details[#details + 1] = "Change its mark " .. tostring(change.from or "") .. " -> " .. tostring(change.to) .. " first (free; Restore switches it back)."
            elseif selected and selected.match_kind == "family" then
                details[#details + 1] = "Same-family substitute; keep the owned mark/pattern. The imported weapon's move set may differ."
            end
        end
        for i, slot in ipairs(A.curio_slots or {}) do
            local selected, target = plan.items[slot], plan.curio_targets and plan.curio_targets[slot]
            if target then
                details[#details + 1] = "Curio " .. i .. ": " .. (selected and (tostring(selected.display.blessings[1] and selected.display.blessings[1].text or selected.display.name)
                    .. " (..." .. tostring(selected.id):sub(-8) .. ")") or "keep current")
            end
        end
        popup("Apply to " .. loadout(plan) .. "?", table.concat(details, "\n"), function()
            assert(state.plan == plan and C.equal(q, Transaction.quote(plan, C)), "Review changed; confirm again.")
            A.guard(plan); state.consent.overwrite = C.copy(q); execute(plan)
        end)
    end)
end
function mod.restore()
    if state.busy then return end
    safely(function()
        local c = A.context()
        local snapshot, path = Store.latest(c.character)
        assert(snapshot.slot == c.slot, "Select " .. (A.slot_label and A.slot_label(snapshot.slot) or "the saved loadout") .. " in Inventory, close Inventory, then restore.")
        assert(snapshot.version == A.Parser.talents_version(c.profile), "Snapshot talent version is outdated. Manual restoration required; no changes made.")
        local plan = {character = c.character, slot = c.slot, preset = C.copy(A.ProfileUtils.get_profile_preset(c.slot)),
            version = snapshot.version, layout = require(c.profile.archetype.talent_layout_file_path),
            nodes = A.Parser.filter_layout_talents(c.profile, "talent_layout_file_path", snapshot.nodes),
            selections = C.copy(snapshot.loadout), apply_talents = true}
        if c.profile.archetype.specialization_talent_layout_file_path then
            plan.specialization = {layout = require(c.profile.archetype.specialization_talent_layout_file_path),
                node_tiers = A.Parser.filter_layout_talents(c.profile, "specialization_talent_layout_file_path", snapshot.nodes)}
            local spec_valid, spec_errors = C.validate_tree(plan.specialization.layout, plan.specialization.node_tiers, c.profile.expertise_points or 0)
            assert(spec_valid, "Saved specialization cannot be restored: " .. table.concat(spec_errors, "; "))
        end
        local valid, errors = C.validate_tree(plan.layout, plan.nodes, c.profile.talent_points or 0)
        assert(valid, "Saved talents are no longer valid: " .. table.concat(errors, "; "))
        popup("Restore snapshot to " .. tostring(c.slot_label or c.slot) .. "?", "Snapshot: " .. path .. "\nRestore the two weapon selections, their marks and saved talents. No currency is spent. Existing crafting changes remain. Missing/sold weapons prevent restoration.", function()
            A.guard(plan)
            local request = A.inventory(c.character, true)
            changed(); state.busy, state.started = true, now()
            message("Checking saved weapon ownership before restore...", "busy")
            request:next(function(inv)
                A.guard(plan)
                for _, id in pairs(plan.selections) do assert(inv[id], "Saved weapon is no longer owned; no restore was started.") end
                -- Marks changed by an import go back to what the snapshot recorded.
                local chain = A.Promise.resolved()
                for gear_id, mark_id in pairs(snapshot.marks or {}) do
                    if inv[gear_id] and inv[gear_id].name ~= mark_id then
                        chain = chain:next(function() return A.switch_mark(plan, {gear_id = gear_id, id = mark_id}) end)
                    end
                end
                return chain:next(function() return A.equip(plan) end)
            end):next(function() return A.talents(plan) end):next(function() return A.verify_loadout(plan) end):next(function(profile)
                A.save_preset(plan, profile)
                state.busy, state.started = false, nil; changed(); message("Previous weapons and talents restored and verified. Crafting/resources were not reverted.", "ok")
            end):catch(function(err)
                state.busy, state.started = false, nil; changed(); message("Restore stopped; result may be partial: " .. plain(err), "error")
            end)
        end)
    end)
end
function mod.toggle()
    if not Managers.ui then return end
    -- The hotkey is a normal key; never close the window while typing a link.
    if mod.typing and view_open() then return end
    local ok, err = pcall(function()
        if view_open() then Managers.ui:close_view(VIEW)
        else A.context(); Managers.ui:open_view(VIEW) end
    end)
    -- The window is closed, so the status line can't show why it didn't open.
    if not ok then message(plain(err), "error"); if mod.notify then pcall(mod.notify, mod, "Lantern Loadout: " .. plain(err)) end end
end
mod:add_require_path(prefix .. "view")
mod:register_view({view_name = VIEW, view_transitions = {},
    view_settings = {init_view_function = function() return true end, class = "LanternLoadoutView",
        -- The talent screen's package holds the talent icons the trees use.
        path = prefix .. "view", package = {"packages/ui/views/options_view/options_view", "packages/ui/views/talent_builder_view/talent_builder_view"},
        disable_game_world = false, game_world_blur = 1.1, load_always = true, load_in_hub = true,
        state_bound = true, use_transition_ui = false, display_name = "mod_name"},
    view_options = {close_all = false, close_previous = false}})
mod:io_dofile(prefix .. "view")
local accept_build
local function finish_fetch(done, result, source, why)
    if why == "bot_check" then return open_in_browser(source, state.fetch_origin == "clipboard") end
    if not done then message(result, "error"); notify("Lantern Loadout: " .. tostring(result)); return end
    local b, err = C.parse(result, source)
    assert(b, err)
    return accept_build(b)
end
accept_build = function(b)
    state.build = b
    state.revision = state.revision + 1
    state.update_notice = mod.changes_since_applied(b)
    pcall(note_latest, b)
    mod.record_history(b)
    local title = b.name .. " (" .. tostring(b.class_name) .. (b.author and ", by " .. b.author or "") .. ")"
    local ok, c = pcall(A.context)
    if ok and c.profile.archetype.name ~= b.class then
        message("Imported " .. title .. ". " .. A.class_mismatch(b, c.profile), "warn")
    elseif state.update_notice then
        -- Set after review starts so the change list stays visible while it runs.
        if setting("auto_review", true) then mod.review(true) end
        local text = "Changed since you applied it to " .. tostring(state.update_notice.applied) .. ": " .. table.concat(state.update_notice.changes, ", ")
        message("Imported " .. title .. ". " .. text .. (state.busy and ". Reviewing..." or ". Review, then Apply to update."), state.busy and "busy" or "warn")
        notify("Lantern Loadout: " .. b.name .. " was updated. " .. text .. ".")
        return
    elseif setting("auto_review", true) then
        message("Imported " .. title .. ". Reviewing...", "busy")
        mod.review(true)
    else
        message("Imported " .. title .. ". Press Review to compare with your inventory.", "ok")
    end
    notify("Lantern Loadout: imported " .. b.name .. ". Open the importer to review.")
end
-- Update all: every loadout whose build changed, one after another. Each is
-- selected, its new version imported and reviewed; you confirm Apply as usual and
-- the next one follows. A failed or cancelled Apply ends the run.
function mod.update_all()
    local queue = {}
    for _, row in ipairs(mod.loadout_rows() or {}) do
        if row.build and row.build.url and #(row.changes or {}) > 0 then queue[#queue + 1] = {id = row.id, url = row.build.url, label = row.label} end
    end
    if #queue == 0 then return message("Every loadout's build is up to date. Press Check builds for updates first if you haven't.", "ok") end
    state.update_queue, state.update_total = queue, #queue
    mod.update_next()
end
function mod.update_next()
    local queue = state.update_queue
    local job = queue and table.remove(queue, 1)
    if not job then
        if queue then state.update_queue, state.update_current = nil, nil; message("All " .. tostring(state.update_total) .. " loadouts are updated.", "ok") end
        return
    end
    local ok, err = pcall(A.select_loadout, job.id)
    if not ok then state.update_queue = nil; return message("Update all stopped: " .. plain(err), "error") end
    state.loadout_hint, state.update_current = nil, job.label .. " (" .. (state.update_total - #queue) .. " of " .. state.update_total .. ")"
    mod.import_url(job.url)
end

-- My Builds: loadouts you saved, and builds from share codes (newest first).
local MY_BUILDS_MAX = 50
function mod.my_builds() return stored_table("my_builds") end
local function add_my_build(b)
    local list = mod.my_builds()
    b.id = "my-" .. today():gsub("%W", "") .. "-" .. tostring(math.random(100000, 999999))
    b.saved_at = today()
    table.insert(list, 1, b)
    while #list > MY_BUILDS_MAX do table.remove(list) end
    store_table("my_builds", list)
    state.revision = state.revision + 1
end
-- Teammates whose build you can copy: {player, name, class}.
function mod.teammates()
    local ok, list = pcall(A.teammates)
    local out = {}
    for _, p in ipairs(ok and list or {}) do
        local profile = p:profile()
        out[#out + 1] = {player = p, name = tostring(p:name()), class = profile and profile.archetype and profile.archetype.name}
    end
    return out
end
-- Saves a teammate's build (talents, Stimm Lab, weapons, curios) to My Builds.
function mod.save_teammate_build(index)
    local mate = mod.teammates()[index]
    if not mate then return message("That player is no longer in your session.", "warn") end
    local ok, b = pcall(A.build_from_profile, mate.player:profile())
    if not ok then return message("Could not read " .. mate.name .. "'s build: " .. plain(b), "error") end
    b.name, b.from_player = C.clean(mate.name .. "'s " .. tostring(b.class_name)):sub(1, 80), mate.name
    add_my_build(b)
    message("Saved " .. b.name .. " to My Builds. Click it there to load and review it.", "ok")
end
-- Saves the selected loadout. name: your text, or the build on it / class and loadout.
function mod.save_my_build(name)
    local c = A.context()
    if state.busy then return message("Wait for the current step to finish.", "warn") end
    local rec = mod.loadout_builds(c.character)[tostring(c.slot)]
    local default = type(rec) == "table" and rec.name or (tostring(C.class_names[c.profile.archetype.name] or "") .. ": " .. tostring(c.slot_label or ("Loadout " .. tostring(c.slot))))
    message("Saving " .. tostring(c.slot_label) .. "...", "busy")
    A.capture_build(c.character):next(function(b)
        b.name = name and name ~= "" and C.clean(name):sub(1, 80) or default
        add_my_build(b)
        message("Saved \"" .. b.name .. "\" to My Builds.", "ok")
    end):catch(function(err) message("Could not save the loadout: " .. plain(err), "error") end)
end
-- Loads a saved build like an imported one (review, then Apply as usual).
function mod.load_my_build(index)
    local b = mod.my_builds()[index]
    if b then accept_build(C.copy(b)) end
end
function mod.delete_my_build(index)
    local list = mod.my_builds()
    local b = table.remove(list, index)
    store_table("my_builds", list)
    state.revision = state.revision + 1
    if b then message("Deleted \"" .. tostring(b.name) .. "\" from My Builds.", "ok") end
end
function mod.copy_share_code(index)
    local b = mod.my_builds()[index]
    if not b then return end
    local ok = pcall(function() return Clipboard.put(C.share_encode(b)) end)
    message(ok and ("Build code for \"" .. tostring(b.name) .. "\" copied. Friends paste it into the link field or press Import code in My Builds.")
        or "Could not copy to the clipboard.", ok and "ok" or "error")
end
-- A share code (pasted text, or the clipboard): saved to My Builds and loaded.
function mod.import_share_code(text)
    if not text then local ok, clip = pcall(function() return Clipboard.get() end); text = ok and clip or "" end
    local b, err = C.share_decode(text)
    if not b then return message(err, "warn") end
    add_my_build(C.copy(b))
    accept_build(b)
    return true
end

-- Browse preview: the build page is downloaded and shown in the window;
-- nothing is imported until you press "Use this build".
function mod.preview_url(url, entry)
    local link = C.url(url)
    if not link then return end
    if state.preview and state.preview.job then return end
    if blocked() then return open_in_browser(link) end
    local ok, job = pcall(Fetch.start, link)
    if not ok then message(plain(job), "error"); return end
    state.preview = {url = link, entry = entry, job = job, loading = true}
    state.revision = state.revision + 1
end
local function poll_preview()
    local p = state.preview
    local done, result, why = Fetch.poll(p.job)
    if done == nil then return end
    p.job, p.loading = nil, false
    if why == "bot_check" then state.preview = nil; state.revision = state.revision + 1; return open_in_browser(p.url) end
    if not done then p.error = tostring(result)
    else
        local b, err = C.parse(result, p.url)
        if b then
            p.build = b
            local ok, tree = pcall(A.preview_tree, b)
            if ok then p.tree = tree else p.tree_error = plain(tree) end
        else p.error = err end
    end
    state.revision = state.revision + 1
end
function mod.preview_confirm()
    local p = state.preview
    if not (p and p.build) or state.busy then return end
    state.preview = nil
    safely(function()
        changed(); state.build, state.last_plan, state.choices, state.review_due, state.update_notice = nil, nil, {}, nil, nil
        state.match_build, state.chain = nil, nil
        accept_build(p.build)
    end)
end
function mod.preview_close()
    if state.preview and state.preview.job then pcall(Fetch.cleanup, state.preview.job) end
    state.preview = nil
    state.revision = state.revision + 1
end
mod.update = function()
    if state.preview and state.preview.job then
        local ok, err = pcall(poll_preview)
        if not ok then state.preview.job, state.preview.loading, state.preview.error = nil, false, plain(err); state.revision = state.revision + 1 end
    end
    -- Once per session, a while after reaching the Mourningstar, check applied builds quietly.
    if not state.auto_checked and setting("auto_check_updates", true) then
        local mode = Managers.state and Managers.state.game_mode
        local hub = mode and mode.game_mode_name and mode:game_mode_name() == "hub"
        if hub then
            state.hub_since = state.hub_since or now()
            if now() - state.hub_since > 20 and not state.fetch and not state.update_check and not state.busy then
                state.auto_checked = true
                pcall(mod.check_updates, true)
            end
        else state.hub_since = nil end
    end
    if state.br.job then
        local ok, err = pcall(poll_browse)
        if not ok then state.br.job, state.br.loading, state.br.error = nil, false, plain(err); state.revision = state.revision + 1 end
    end
    if state.mq.phase then
        local ok, err = pcall(poll_mastery_queue)
        if not ok then state.mq.phase, state.mq.current = nil, nil; message("Mastery list stopped: " .. plain(err), "error") end
    end
    -- Build pages saved in the browser (Ctrl+S) load by themselves while the window is
    -- open. After the mod opened the browser, they're also looked for with the window
    -- closed; such a page waits for the window, so nothing changes mid-game.
    if state.scan_job then
        local ok, found, html = pcall(Fetch.poll, state.scan_job)
        if not ok or found ~= nil then state.scan_job = nil end
        if ok and found then
            state.saved_page = html
            notify("Lantern Loadout: got the build page you saved. Open the Lantern Loadout window to load it.")
        end
    elseif (view_open() or now() < (state.watch_until or 0)) and not state.saved_page and now() >= (state.scan_at or 0) then
        state.scan_at = now() + 2
        local ok, job = pcall(Fetch.start_scan)
        if ok then state.scan_job = job end
    end
    if state.saved_page and not state.busy and view_open() then
        local html = state.saved_page
        state.saved_page = nil
        mod.import_saved_page(html)
    end
    if state.update_check and not state.fetch then
        local ok, err = pcall(poll_update_check)
        if not ok then state.update_check = nil; message("Update check stopped: " .. plain(err), "error") end
    end
    if state.fetch then
        local job = state.fetch
        local ok = safely(function()
            local done, result, why = Fetch.poll(job)
            if done == nil then return end
            state.fetch, state.busy = nil, false
            finish_fetch(done, result, job.source, why)
        end)
        if not ok then state.fetch, state.busy = nil, false end
    elseif state.pending_apply and not state.busy then
        state.pending_apply = nil
        mod.apply()
    elseif state.review_due and not state.busy and now() >= state.review_due then
        mod.review()
    elseif state.busy and state.started and now() - state.started > 90 then
        message("Request has not completed within 90 seconds. Its server result is uncertain. Further actions are locked until it settles; inspect the snapshot journal. Do not retry or restart to force a second spend.", "error")
    end
end
mod.on_setting_changed = function() if state.build and not state.busy then mod.request_review() end end
-- Starting the download helper stalls the game briefly, so it happens while
-- the game is loading (startup and loading screens), never on a click.
pcall(function() Fetch.warm() end)
mod.on_game_state_changed = function(status, state_name)
    if status == "enter" and (state_name == "StateLoading" or state_name == "StateMainMenu") then pcall(function() Fetch.warm() end) end
end
mod.on_unload = function() pcall(function() Fetch.stop() end) end
mod.on_disabled = function()
    state.disabled = true
    if view_open() then Managers.ui:close_view(VIEW, true) end
end
mod.on_enabled = function() state.disabled = false end
mod:command("ll", "Open the build importer. Optionally pass a Gameslantern link: /ll <link>", function(...)
    local text = table.concat({...}, " ")
    if text:match("%S") then
        -- Import first so the window's clipboard check sees the busy state.
        mod.import_url(text)
        if not view_open() then mod.toggle() end
    else mod.toggle() end
end)
mod:command("ll_mastery", "Open the Mastery tab: pick weapon families to max with Auto Max Mastery", function() mod.open_mastery() end)
mod:command("ll_perf", "Time the window's work per frame (for slowness reports); run again to stop", function()
    local perf = mod.view_perf
    if not perf then mod:echo("Open the Lantern Loadout window once, then run /ll_perf again."); return end
    perf.enabled, perf.stats, perf.next_report = not perf.enabled, {}, nil
    mod:echo(perf.enabled and "Lantern Loadout timing on: use the window (switch tabs) for a few seconds; results appear here every 3 s. /ll_perf stops it."
        or "Lantern Loadout timing off.")
end)
mod:command("ll_report", "Copy a bug report (no account IDs) to the clipboard", function() mod.copy_report() end)
-- /ll_selftest: read-only checks of what the window needs from the game. Nothing
-- is bought, crafted, saved or applied. One chat line per check.
function mod.selftest()
    local c
    local function check(name, fn)
        local ok, detail = pcall(fn)
        mod:echo((ok and "OK    " or "FAIL  ") .. name .. ": " .. (ok and tostring(detail) or plain(detail)))
    end
    mod:echo("Lantern Loadout " .. mod.VERSION .. " self-test (read only):")
    check("character and loadout", function() c = A.context(); return tostring(c.slot_label) end)
    check("loadout list", function() return #(mod.loadout_rows() or {}) .. " loadouts" end)
    check("equipped weapons", function() local w = A.current_weapons(); return (w[1] and w[1].name or "-") .. " / " .. (w[2] and w[2].name or "-") end)
    check("download helper", function() return Fetch.helper_alive() and "running" or "not running yet (starts with the next download)" end)
    check("clipboard", function() return type(Clipboard.get()) == "string" and "readable" or "empty" end)
    check("talent tree, your picks, descriptions", function()
        local class = c.profile.archetype.name
        local tree, desc = A.preview_tree({class = class, talents = {}}), nil
        for _, n in ipairs(tree.layout.nodes) do if not desc and (n.cost or 0) > 0 then desc = A.talent_description(class, n.talent) end end
        return #tree.layout.nodes .. " nodes, picks " .. (tree.mine and "read" or "NOT read") .. ", descriptions " .. (desc and "work" or "MISSING")
    end)
    check("saved builds", function() return #mod.my_builds() .. " saved" end)
    if not c then return end
    local ok, promise = pcall(A.capture_build, c.character)
    if not ok then return mod:echo("FAIL  save current loadout: " .. plain(promise)) end
    promise:next(function(b)
        local code = C.share_encode(b)
        local back = C.share_decode(code)
        mod:echo((back and #back.talents == #b.talents and "OK    " or "FAIL  ") .. "save current loadout + share code: " .. #b.talents .. " talents, " ..
            #(b.stimm or {}) .. " Stimm Lab, " .. #b.weapons .. " weapons, " .. #b.curios .. " curios (not stored)")
    end):catch(function(err) mod:echo("FAIL  save current loadout: " .. plain(err)) end)
    local owned_ok, owned = pcall(A.owned_weapons, c.character)
    if owned_ok then
        owned:next(function(list) mod:echo("OK    your weapons for READY marks: " .. #list .. " kinds") end)
            :catch(function(err) mod:echo("FAIL  your weapons: " .. plain(err)) end)
    end
end
mod:command("ll_selftest", "Check what the window needs from the game (read only)", function() mod.selftest() end)
-- A build page saved from the browser, for when Gameslantern's bot check blocks
-- downloads. Read as data only; its canonical link says which build it is.
local function import_html(html)
    local source = C.url(html:match('<link[^>]-rel="canonical"[^>]-href="([^"]+)"') or "") or "Saved HTML file (offline; freshness unverified)"
    local b, err = C.parse(html, source)
    assert(b, err)
    changed(); state.build, state.last_plan, state.choices, state.review_due, state.update_notice = nil, nil, {}, nil, nil
    state.match_build, state.chain = nil, nil
    accept_build(b)
end
function mod.import_file(path)
    if state.busy then message("Still working on the previous step; wait for it to finish.", "warn"); return end
    return safely(function()
        assert(path and path ~= "", "Provide the absolute path of a saved HTML page.")
        local html = Store.read(path)
        assert(html, "Cannot read " .. path .. ". If the path has non-English letters, move the file to e.g. C:\\Temp and try again.")
        import_html(html)
    end)
end
-- A page just saved in the browser (found in Downloads by the helper).
function mod.import_saved_page(html)
    if state.busy then message("Still working on the previous step; wait for it to finish.", "warn"); return end
    return safely(function() import_html(html) end)
end
mod:command("ll_file", "Import a saved Gameslantern HTML page: /ll_file <absolute-path>", function(...)
    mod.import_file((table.concat({...}, " "):gsub('^"(.*)"$', "%1")))
end)
return mod
