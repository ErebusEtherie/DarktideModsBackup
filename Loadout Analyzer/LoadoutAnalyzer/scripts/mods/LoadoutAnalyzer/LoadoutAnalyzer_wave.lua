local mod = get_mod("LoadoutAnalyzer")

-- The Custom Wave page's counts, saved as { [breed] = count }.

local function saved_counts()
    return mod:get("drill_custom") or {}
end

local function enemies()
    local list = {}
    for _, group in ipairs(mod.catalog.wave_groups) do
        for _, enemy in ipairs(group.enemies) do list[#list + 1] = enemy end
    end
    return list
end

function mod.breed_display_name(breed_name, fallback)
    local ok, text = pcall(function()
        return Localize(mod:original_require("scripts/settings/breed/breeds")[breed_name].display_name)
    end)
    if ok and type(text) == "string" and not text:find("^<") then return text end
    return fallback or (tostring(breed_name):gsub("_", " "))
end

local function enemy_max(enemy)
    return enemy.boss and 1 or mod.catalog.wave_limits.per_enemy
end

-- In catalog order, within the limits even if the saved values aren't.
local function chosen_spawns(counts)
    counts = counts or saved_counts()
    local spawns, total = {}, 0
    for _, enemy in ipairs(enemies()) do
        local wanted = math.min(tonumber(counts[enemy.breed]) or 0, enemy_max(enemy))
        local count = math.min(wanted, mod.catalog.wave_limits.total - total)
        if count > 0 then
            spawns[#spawns + 1] = { breed = enemy.breed, count = count, name = enemy.name }
            total = total + count
        end
    end
    return spawns, total
end

function mod.wave_total()
    local _, total = chosen_spawns()
    return total
end

function mod.wave_total_of(counts)
    local _, total = chosen_spawns(counts)
    return total
end

-- Only known enemies, in whole numbers. The limits are applied when the counts are read.
function mod.wave_clean(counts)
    local clean = {}
    for _, enemy in ipairs(enemies()) do
        local count = math.floor(tonumber(counts[enemy.breed]) or 0)
        if count > 0 then clean[enemy.breed] = count end
    end
    return clean
end

function mod.wave_count(breed)
    for _, spawn in ipairs((chosen_spawns())) do
        if spawn.breed == breed then return spawn.count end
    end
    return 0
end

function mod.wave_group_count(group)
    local total = 0
    for _, enemy in ipairs(group.enemies) do total = total + mod.wave_count(enemy.breed) end
    return total
end

-- Moves a count by `change`, as far as its own maximum and the wave's total allow.
function mod.wave_change(enemy, change)
    local current = mod.wave_count(enemy.breed)
    local room = mod.catalog.wave_limits.total - mod.wave_total()
    local value = math.max(0, math.min(current + change, enemy_max(enemy), current + room))
    local counts = saved_counts()
    counts[enemy.breed] = value
    mod:set("drill_custom", counts)
    return value
end

function mod.wave_clear()
    mod:set("drill_custom", {})
end

function mod.wave_row_label(enemy)
    local name = mod.breed_display_name(enemy.breed, enemy.name)
    return enemy.curio and (mod:localize("curio_" .. enemy.curio) .. ": " .. name) or name
end

-- Saved custom waves differ by what's in them, so `signature` separates their comparisons.
function mod.wave_scenario(entry)
    local spawns, total = chosen_spawns()
    local parts = {}
    for i, spawn in ipairs(spawns) do
        parts[i] = spawn.breed .. "=" .. spawn.count
    end
    return {
        id = entry.id,
        name = string.format("%s (%d)", entry.name, total),
        spawns = spawns,
        signature = table.concat(parts, ","),
    }
end
