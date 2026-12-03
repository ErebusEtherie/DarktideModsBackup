local mod = get_mod("LoadoutAnalyzer")

-- ---------------------------------------------------------------------------
-- Loadout exporter. Darktide keeps talent presets client-side (Steam cloud
-- save, binary) but stores only item gear_ids in them; the items themselves
-- (perks, blessings, curio traits) live on the backend. This resolves both and
-- writes every character's equipped loadout and saved presets to
--   <mod folder>/loadouts.json
-- so tooling outside the game (the /darktide-loadout skill) can read it.
--
-- Runs from the mod window and whenever the inventory view closes.
-- ---------------------------------------------------------------------------

local OUT_PATH = "./../mods/LoadoutAnalyzer/loadouts.json"
local NAMES_PATH = "./../mods/LoadoutAnalyzer/loc_names.json"

local dump_io, dump_os = mod.raw_io, mod.raw_os

-- Minimal JSON encoder. Arrays are tables whose keys are exactly 1..n; empty
-- tables encode as {}. Keys are sorted so diffs between dumps stay readable.
local function encode(v, indent)
    local t = type(v)
    if t == "number" then
        if v ~= v or v == math.huge or v == -math.huge then return "null" end
        if v == math.floor(v) and math.abs(v) < 1e15 then return string.format("%d", v) end
        return string.format("%.6g", v)
    elseif t == "string" then
        return '"' .. v:gsub('[%c\\"]', function(c)
            if c == "\\" or c == '"' then return "\\" .. c end
            return string.format("\\u%04x", c:byte())
        end) .. '"'
    elseif t == "boolean" then
        return v and "true" or "false"
    elseif t == "table" then
        local pad = indent .. "  "
        local n, count = #v, 0
        for _ in pairs(v) do count = count + 1 end
        if count == 0 then return "{}" end
        local parts = {}
        if n == count then
            for i = 1, n do parts[i] = pad .. encode(v[i], pad) end
            return "[\n" .. table.concat(parts, ",\n") .. "\n" .. indent .. "]"
        end
        local keys = {}
        for k in pairs(v) do keys[#keys + 1] = tostring(k) end
        table.sort(keys)
        for i, k in ipairs(keys) do
            local val = v[k]
            if val == nil then val = v[tonumber(k)] end
            parts[i] = pad .. encode(k, pad) .. ": " .. encode(val, pad)
        end
        return "{\n" .. table.concat(parts, ",\n") .. "\n" .. indent .. "}"
    end
    return encode(tostring(v), indent)
end

-- Copies the scalar fields of a perk/trait/stat entry. Entries are plain
-- tables ({id, rarity, value}) but may carry userdata-ish extras; keep only
-- what JSON can hold.
local function scalar_fields(entry)
    if type(entry) ~= "table" then return entry end
    local out = {}
    for k, v in pairs(entry) do
        local tv = type(v)
        if tv == "string" or tv == "number" or tv == "boolean" then
            out[k] = v
        end
    end
    return out
end

local function list_of(entries)
    if type(entries) ~= "table" then return nil end
    local out = {}
    for i = 1, #entries do out[i] = scalar_fields(entries[i]) end
    return #out > 0 and out or nil
end

local function item_to_table(item)
    if not item then return nil end
    local function field(name)
        local ok, v = pcall(function() return item[name] end)
        return ok and v or nil
    end

    local display_name = field("display_name")
    local localized
    if type(display_name) == "string" and Localize then
        local ok, text = pcall(Localize, display_name)
        if ok then localized = text end
    end

    return {
        gear_id = field("gear_id"),
        name = field("name"),
        display_name = display_name,
        display_name_localized = localized,
        item_type = field("item_type"),
        weapon_template = field("weapon_template"),
        rarity = field("rarity"),
        item_level = field("itemLevel"),
        base_item_level = field("baseItemLevel"),
        perks = list_of(field("perks")),
        traits = list_of(field("traits")),
        base_stats = list_of(field("base_stats")),
    }
end

-- Only slots that affect gameplay; cosmetics (emotes, body, gear skins...)
-- made the dump ~1 MB.
local GAMEPLAY_SLOT_PREFIXES = {
    "slot_primary", "slot_secondary", "slot_attachment", "slot_pocketable",
    "slot_device", "slot_luggable",
}

local function is_gameplay_slot(slot)
    for i = 1, #GAMEPLAY_SLOT_PREFIXES do
        if slot:sub(1, #GAMEPLAY_SLOT_PREFIXES[i]) == GAMEPLAY_SLOT_PREFIXES[i] then return true end
    end
    return false
end

-- widget_name -> layout node for every talent layout of an archetype.
local function node_lookup(archetype)
    local lookup = {}
    for _, path in ipairs({ archetype.talent_layout_file_path, archetype.specialization_talent_layout_file_path }) do
        if path then
            local ok, layout = pcall(mod.original_require, mod, path)
            if ok and layout and layout.nodes then
                for _, node in ipairs(layout.nodes) do lookup[node.widget_name] = node end
            end
        end
    end
    return lookup
end

local function talent_entry(archetype, node, rank)
    local name = node.talent
    local def = archetype.talents and archetype.talents[name]
    local localized
    if def and def.display_name and Localize then
        local ok, text = pcall(Localize, def.display_name)
        if ok then localized = text end
    end
    return {
        talent = name,
        name = localized,
        rank = rank,
        node_type = node.type,
        group = node.group_name,
    }
end

local function sort_talents(list)
    table.sort(list, function(a, b) return a.talent < b.talent end)
    return list
end

-- selected: { [widget_name] = rank }
local function resolve_nodes(archetype, lookup, selected)
    local out = {}
    for node_name, rank in pairs(selected or {}) do
        local node = lookup[node_name]
        if type(rank) == "number" and rank > 0 and node and node.talent and node.talent ~= "not_selected" then
            out[#out + 1] = talent_entry(archetype, node, rank)
        end
    end
    return sort_talents(out)
end

local function build_character(profile, gear_list, selected_id, MasterItems)
    local character_id = profile.character_id
    local archetype = profile.archetype
    local lookup = node_lookup(archetype)

    local save_data = Managers.save and Managers.save:character_data(character_id)
    local active_id = save_data and save_data.active_profile_preset_id
    local saved_presets = save_data and save_data.profile_presets or {}

    local equipped = {}
    for slot, item in pairs(profile.loadout or {}) do
        if is_gameplay_slot(slot) then equipped[slot] = item_to_table(item) end
    end

    local resolve_cache = {}
    local function resolve(gear_id)
        if type(gear_id) ~= "string" then return { name = gear_id } end
        if resolve_cache[gear_id] == nil then
            local gear = gear_list[gear_id]
            local item = gear and MasterItems.get_item_instance(gear, gear_id)
            resolve_cache[gear_id] = item and item_to_table(item) or { gear_id = gear_id, missing = true }
        end
        return resolve_cache[gear_id]
    end

    local presets = {}
    for i = 1, #saved_presets do
        local preset = saved_presets[i]
        local loadout = {}
        for slot, gear_id in pairs(preset.loadout or {}) do
            if is_gameplay_slot(slot) then loadout[slot] = resolve(gear_id) end
        end
        presets[i] = {
            slot_number = i,
            id = preset.id,
            icon = preset.custom_icon_key,
            name = preset.betterloadouts_name or preset.custom_name,
            active = preset.id == active_id or nil,
            talents_version = preset.talents_version,
            talents = resolve_nodes(archetype, lookup, preset.talents),
            loadout = loadout,
        }
    end

    return {
        character_id = character_id,
        name = profile.name,
        archetype = archetype and archetype.name,
        level = profile.current_level,
        selected = character_id == selected_id or nil,
        active_preset_id = active_id,
        equipped = {
            talents = resolve_nodes(archetype, lookup, profile.selected_nodes),
            slots = equipped,
        },
        presets = presets,
    }
end

local dumping = false
local last_dump_clock = -math.huge
local AUTO_DUMP_MIN_INTERVAL = 15 -- seconds; inventory open/close can repeat quickly

function mod.dump_loadouts(silent)
    if dumping then return end
    -- Game clock: the mod sandbox has no os global.
    local clock = Managers.time and Managers.time:has_timer("main") and Managers.time:time("main") or 0
    if silent and clock > 0 and clock - last_dump_clock < AUTO_DUMP_MIN_INTERVAL then return end
    last_dump_clock = clock
    local profiles_service = Managers.data_service and Managers.data_service.profiles
    if not profiles_service then
        if not silent then mod:echo("%s", mod:localize("echo_dump_not_ready")) end
        return
    end
    dumping = true

    -- Required lazily: this chunk runs at mod load, before the backend modules
    -- are guaranteed to exist.
    local MasterItems = mod:original_require("scripts/backend/master_items")

    profiles_service:fetch_all_profiles():next(function(data)
        local ok, err = pcall(function()
            local profiles = data and data.profiles or {}
            local gear_list = data and data.gear or {}
            local selected = data and data.selected_profile
            local selected_id = selected and selected.character_id

            local characters = {}
            for i = 1, #profiles do
                characters[i] = build_character(profiles[i], gear_list, selected_id, MasterItems)
            end

            local doc = {
                exported_at = dump_os.date("%Y-%m-%d %H:%M:%S"),
                characters = characters,
            }

            local file, open_err = dump_io.open(OUT_PATH, "w")
            if not file then error("can't open " .. OUT_PATH .. ": " .. tostring(open_err)) end
            file:write(encode(doc, ""), "\n")
            file:close()

            if not silent then
                mod:echo("%s", mod:localize("echo_dump_wrote", #characters))
            end
        end)
        dumping = false
        if not ok then mod:echo("%s", mod:localize("echo_dump_failed", tostring(err))) end
    end):catch(function(err)
        dumping = false
        mod:echo("%s", mod:localize("echo_dump_failed", tostring(err)))
    end)
end

-- Display names for everything an analysis might need to name: every blessing
-- and perk (master items under content/items/traits and content/items/perks)
-- and every talent of every archetype. Written next to loadouts.json.
local function localized(key)
    if type(key) ~= "string" or key == "" then return nil end
    local ok, text = pcall(Localize, key)
    if not ok or type(text) ~= "string" or text:sub(1, 1) == "<" then return nil end
    return text
end

function mod.dump_names()
    local MasterItems = mod:original_require("scripts/backend/master_items")
    local Archetypes = mod:original_require("scripts/settings/archetype/archetypes")

    local items = {}
    local ok_cache, cache = pcall(MasterItems.get_cached)
    if ok_cache and cache then
        for id, item in pairs(cache) do
            if type(id) == "string" and (id:find("^content/items/traits/") or id:find("^content/items/perks/")) then
                local ok, entry = pcall(function()
                    return {
                        name = localized(item.display_name),
                        description = localized(item.description),
                        item_type = item.item_type,
                    }
                end)
                if ok then items[id] = entry end
            end
        end
    end

    local talents = {}
    for archetype_name, archetype in pairs(Archetypes) do
        local by_name = {}
        for talent_name, def in pairs(archetype.talents or {}) do
            by_name[talent_name] = { name = localized(def.display_name) }
        end
        talents[archetype_name] = by_name
    end

    local breeds = {}
    for breed_name, breed in pairs(mod:original_require("scripts/settings/breed/breeds")) do
        if type(breed) == "table" then breeds[breed_name] = { name = localized(breed.display_name) } end
    end

    local file, err = dump_io.open(NAMES_PATH, "w")
    if not file then error("can't open " .. NAMES_PATH .. ": " .. tostring(err)) end
    file:write(encode({ traits_and_perks = items, talents = talents, breeds = breeds }, ""), "\n")
    file:close()
    return ok_cache
end

function mod.dump_all()
    mod.dump_loadouts(false)
    local ok, err = pcall(mod.dump_names)
    if not ok then mod:echo("%s", mod:localize("echo_dump_failed", tostring(err))) end
end
