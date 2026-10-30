--[[
    StatCalculator — STTM statistics calculator

    PURPOSE:
    Computes EXCLUSIVELY passive bonuses from selected talents in the tree.
    Does not account for: equipment, blessings, curios, weapons, in-combat buffs,
    active keystone effects, or trigger conditions (on_kill, on_hit, etc.)

    USAGE:
    local stats = StatCalculator.calculate(selected_node_ids, "veteran")
    -- stats = { max_health = 0, max_toughness = 0, cooldown_reduction = 0, ... }
    -- These are ONLY cumulative passive bonuses from talents, not absolute values.

    MATH:
    - Flat bonuses: +20 toughness, +50 health — sum directly
    - Percentage bonuses: +10% CDR, +5% crit — sum, then apply to the base
    - Multipliers: x1.1 power, x0.9 cooldown — multiply

    IMPORTANT:
    Base character stats (HP, toughness, stamina) are NOT computed here.
    Another module handles that, or they come from game data when needed.
    StatCalculator returns ONLY the delta from talents.
]]

local StatCalculator = {}
local mod = get_mod("smart_talent_tree_manager")
local DebugFileLog = mod:io_dofile("smart_talent_tree_manager/scripts/mods/smart_talent_tree_manager/utils/debug_file_log") or { write = function() end }
local StatModel = mod:io_dofile("smart_talent_tree_manager/scripts/mods/smart_talent_tree_manager/core/stat_model")

-- Get TalentParser from STTM global (only instance, initialized once)
local function _tp()
    local sttm = rawget(_G, "STTM")
    return sttm and sttm.talent_parser or nil
end

-- ═══════════════════════════════════════════════════════════════════════════
-- RETURN STRUCTURE
-- ═══════════════════════════════════════════════════════════════════════════
--
-- StatCalculator.calculate() returns a table with THREE categories:
--
-- 1. flat_stats — absolute increases (summed):
--    max_health, max_toughness, toughness_regen, stamina, stamina_regen,
--    power, toughness_regen_rate
--
-- 2. percentage_stats — percentage bonuses (summed, then applied):
--    cooldown_reduction, crit_chance, damage_reduction, movement_speed,
--    rending, toughness_damage_reduction, weakspot_damage, stamina_regen_modifier
--
-- 3. armor_type_bonuses — armor-type bonuses (separate):
--    carapace_damage, unarmored_damage, flak_damage, maniac_damage,
--    specialist_damage, elite_damage
--
-- Each category contains:
--   {
--     stat_name = {
--       value = number,          -- cumulative value
--       sources = { ... },       -- list of source nodes
--       is_flat = true/false,    -- bonus type
--       count = N,               -- how many talents provide this bonus
--     }
--   }

-- ═══════════════════════════════════════════════════════════════════════════
-- BONUS CLASSIFICATION
-- ═══════════════════════════════════════════════════════════════════════════

-- Flat stats — added directly (_health, _toughness, _power, etc.)
-- Classification is delegated to the single source of truth (StatModel.classify).
local function _classify_bucket(stat_name)
    local c = StatModel.classify(stat_name, 1)
    return c and c.bucket or "pct"
end

-- ═══════════════════════════════════════════════════════════════════════════
-- INITIALIZATION
-- ═══════════════════════════════════════════════════════════════════════════

function StatCalculator.initialize()
    mod:info("[STTM] StatCalculator: Initializing...")
end

-- ═══════════════════════════════════════════════════════════════════════════
-- MAIN FUNCTION
-- ═══════════════════════════════════════════════════════════════════════════

--[[
    calculate(selected_nodes, archetype)

    Parameters:
      selected_nodes — { "veteran_tier1_node1", "veteran_tier2_node3", ... }
      archetype — "veteran" | "zealot" | "psyker" | "ogryn"

    Returns:
      {
        flat_stats = {
          max_health = { value = 50, sources = {...}, count = 2 },
          max_toughness = { value = 25, sources = {...}, count = 1 },
          ...
        },
        percentage_stats = {
          cooldown_reduction = { value = 15, sources = {...}, count = 3 },
          crit_chance = { value = 5, sources = {...}, count = 1 },
          ...
        },
        armor_type_bonuses = {
          flak_damage = { value = 10, sources = {...}, count = 1 },
          ...
        },
        summary = {
          flat_total = 5,
          percentage_total = 8,
          armor_total = 2,
        }
      }
]]
function StatCalculator.calculate(selected_nodes, archetype)
    if not selected_nodes then
        DebugFileLog.write("[STTM] StatCalc: nil nodes, returning empty")
        return StatCalculator._empty_result()
    end
    DebugFileLog.write("[STTM] StatCalc ENTER: " .. #selected_nodes .. " nodes, arch=" .. tostring(archetype))
    if #selected_nodes == 0 then
        DebugFileLog.write("[STTM] StatCalc: no nodes, returning empty")
        return StatCalculator._empty_result()
    end

    local tp = _tp()
    if not tp then
        DebugFileLog.write("[STTM] StatCalc: _tp() returned nil")
        return StatCalculator._empty_result()
    end
    local tree = tp.get_talent_tree(archetype)
    if not tree then
        DebugFileLog.write("[STTM] StatCalc: no tree for " .. tostring(archetype))
        return StatCalculator._empty_result()
    end

    -- Dump first 5 parser node IDs for comparison
    local pids = {}
    local pc = 0
    for nid, _ in pairs(tree.nodes) do
        pc = pc + 1
        if pc <= 5 then table.insert(pids, nid) end
    end
    DebugFileLog.write("[STTM] StatCalc: tree has " .. pc .. " nodes. Sample IDs: " .. table.concat(pids, ", "))

    -- Dump first 3 view talent IDs for comparison
    local vids = {}
    for i = 1, math.min(3, #selected_nodes) do
        table.insert(vids, selected_nodes[i])
    end
    DebugFileLog.write("[STTM] StatCalc: view talent sample: " .. table.concat(vids, ", "))

    local result = {
        flat_stats = {},
        percentage_stats = {},
        armor_type_bonuses = {},
        summary = { flat_total = 0, percentage_total = 0, armor_total = 0 },
    }

    DebugFileLog.write(string.format("[STTM] StatCalc: %d talent IDs, arch=%s", #selected_nodes, tostring(archetype)))
    for _, node_id in ipairs(selected_nodes) do
        -- Try exact match, then strip archetype prefix
        local node = tree.nodes[node_id]
        if not node then
            local stripped = tostring(node_id):gsub("^" .. (archetype or "") .. "_", "")
            node = tree.nodes[stripped]
        end
        if not node then
            -- Try matching by partial name (fallback)
            for nid, nd in pairs(tree.nodes) do
                if tostring(node_id):find(nid, 1, true) or tostring(nid):find(node_id, 1, true) then
                    node = nd
                    break
                end
            end
        end
        if node then
            local stat_count = 0
            for _ in pairs(node.stats or {}) do stat_count = stat_count + 1 end
            if stat_count > 0 then
                DebugFileLog.write(string.format("[STTM] StatCalc: node %s has %d stats", tostring(node_id), stat_count))
            end
        else
            DebugFileLog.write("[STTM] StatCalc: node NOT FOUND in tree: " .. tostring(node_id))
        end
        if node and node.stats then
            StatCalculator._process_node_stats(result, node)
        end
    end

    StatCalculator._compute_summary(result)

    return result
end

-- ═══════════════════════════════════════════════════════════════════════════
-- PROCESSING A SINGLE NODE
-- ═══════════════════════════════════════════════════════════════════════════

function StatCalculator._process_node_stats(result, node)
    for stat_name, stat_data in pairs(node.stats) do
        if stat_name ~= "keywords" and stat_data and stat_data.value then
            local norm = StatModel.normalize_stat(stat_name)
            local value = stat_data.value
            local source = {
                node_id = node.id,
                node_name = node.name,
                tier = node.tier,
            }

            if string.find(stat_name, "stamina", 1, true) or string.find(stat_name, "max_health", 1, true) then
                mod:info(string.format("[STTM] StatCalc dump: raw_key=%s raw_value=%s norm=%s bucket=%s (node=%s)", stat_name, tostring(stat_data.value), norm, bucket ~= nil and bucket or "-", node.id))
            end
            if bucket == "flat" then
                StatCalculator._add_flat_stat(result, norm, value, source)

            elseif bucket == "armor" then
                StatCalculator._add_armor_stat(result, norm, value, source)

            else
                StatCalculator._add_percentage_stat(result, norm, value, source)

            end
        end
    end
end

-- A single talent node may emit several raw keys that resolve to the SAME
-- normalized stat (e.g. cleave boost -> attack + impact hit-mass). Cap that
-- node's contribution at its MAX value instead of summing the duplicates into
-- a doubled bonus. Different nodes still add up normally.
function StatCalculator._node_max(result, stat_name, node_id)
    result._nmax = result._nmax or {}
    local k = stat_name .. "\0" .. (node_id or "?")
    return result._nmax[k] or 0, k
end

function StatCalculator._add_flat_stat(result, stat_name, value, source)
    if not result.flat_stats[stat_name] then
        result.flat_stats[stat_name] = {
            value = 0,
            sources = {},
            is_flat = true,
            count = 0,
        }
    end

    local stat = result.flat_stats[stat_name]
    local cur, k = StatCalculator._node_max(result, stat_name, source and source.node_id)
    if value > cur then
        stat.value = stat.value + (value - cur)
        result._nmax[k] = value
    end
    stat.count = stat.count + 1
    local seen = false
    for _, s in ipairs(stat.sources) do if s.node_id == (source and source.node_id) then seen = true; break end end
    if not seen then table.insert(stat.sources, source) end
end

function StatCalculator._add_percentage_stat(result, stat_name, value, source)
    if not result.percentage_stats[stat_name] then
        result.percentage_stats[stat_name] = {
            value = 0,
            sources = {},
            is_flat = false,
            count = 0,
        }
    end

    local stat = result.percentage_stats[stat_name]
    local cur, k = StatCalculator._node_max(result, stat_name, source and source.node_id)
    if value > cur then
        stat.value = stat.value + (value - cur)
        result._nmax[k] = value
    end
    stat.count = stat.count + 1
    local seen = false
    for _, s in ipairs(stat.sources) do if s.node_id == (source and source.node_id) then seen = true; break end end
    if not seen then table.insert(stat.sources, source) end
end

function StatCalculator._add_armor_stat(result, stat_name, value, source)
    if not result.armor_type_bonuses[stat_name] then
        result.armor_type_bonuses[stat_name] = {
            value = 0,
            sources = {},
            is_flat = false,
            count = 0,
        }
    end

    local stat = result.armor_type_bonuses[stat_name]
    local cur, k = StatCalculator._node_max(result, stat_name, source and source.node_id)
    if value > cur then
        stat.value = stat.value + (value - cur)
        result._nmax[k] = value
    end
    stat.count = stat.count + 1
    local seen = false
    for _, s in ipairs(stat.sources) do if s.node_id == (source and source.node_id) then seen = true; break end end
    if not seen then table.insert(stat.sources, source) end
end

-- ═══════════════════════════════════════════════════════════════════════════
-- SUMMARY
-- ═══════════════════════════════════════════════════════════════════════════

function StatCalculator._compute_summary(result)
    local flat_count = 0
    for _ in pairs(result.flat_stats) do flat_count = flat_count + 1 end

    local pct_count = 0
    for _ in pairs(result.percentage_stats) do pct_count = pct_count + 1 end

    local armor_count = 0
    for _ in pairs(result.armor_type_bonuses) do armor_count = armor_count + 1 end

    result.summary = {
        flat_total = flat_count,
        percentage_total = pct_count,
        armor_total = armor_count,
    }
end

function StatCalculator._empty_result()
    return {
        flat_stats = {},
        percentage_stats = {},
        armor_type_bonuses = {},
        summary = { flat_total = 0, percentage_total = 0, armor_total = 0 },
    }
end

-- ═══════════════════════════════════════════════════════════════════════════
-- FORMATTING FOR UI
-- ═══════════════════════════════════════════════════════════════════════════

--[[
    format_for_display(result)

    Returns a formatted list for display in the UI stats panel:
    {
      { label = "+50 Health",        color = "green",  sources = "2 talents" },
      { label = "+15% CDR",          color = "blue",   sources = "3 talents" },
      { label = "+10% Flak Damage",  color = "orange", sources = "1 talent" },
      ...
    }
]]
function StatCalculator.format_for_display(result)
    local display = {}

    local stat_labels = {
        max_health = { label = "Health", icon = "+" },
        max_health_damage_taken = { label = "Max HP Dmg/Hit", icon = "+" },
        max_toughness = { label = "Toughness", icon = "+" },
        toughness_regen = { label = "Tough. Regen", icon = "+" },
        stamina = { label = "Stamina", icon = "+" },
        stamina_regen = { label = "Stamina Regen", icon = "+" },
        power = { label = "Power", icon = "+" },
        cooldown_reduction = { label = "CDR", icon = "+", is_pct = true },
        crit_chance = { label = "Crit Chance", icon = "+", is_pct = true },
        crit_damage = { label = "Crit Damage", icon = "+", is_pct = true },
        damage_reduction = { label = "Damage Reduction", icon = "+", is_pct = true },
        movement_speed = { label = "Movement Speed", icon = "+", is_pct = true },
        rending = { label = "Rending", icon = "+", is_pct = true },
        toughness_damage_reduction = { label = "Tough. DR", icon = "+", is_pct = true },
        weakspot_damage = { label = "Weakspot Damage", icon = "+", is_pct = true },
        stamina_regen_modifier = { label = "Stamina Regen", icon = "+", is_pct = true },
        carapace_damage = { label = "Carapace Dmg", icon = "+", is_pct = true },
        unarmored_damage = { label = "Unarmored Dmg", icon = "+", is_pct = true },
        flak_damage = { label = "Flak Dmg", icon = "+", is_pct = true },
        maniac_damage = { label = "Maniac Dmg", icon = "+", is_pct = true },
        specialist_damage = { label = "Specialist Dmg", icon = "+", is_pct = true },
        elite_damage = { label = "Elite Dmg", icon = "+", is_pct = true },
        cleave = { label = "Cleave", icon = "+", is_pct = true },
        companion_damage = { label = "Companion Dmg", icon = "+", is_pct = true },
        companion_damage_vs_special = { label = "Companion Dmg (Special)", icon = "+", is_pct = true },
        companion_damage_vs_elites = { label = "Companion Dmg (Elite)", icon = "+", is_pct = true },
    }

    for stat_name, stat in pairs(result.flat_stats) do
        local info = stat_labels[stat_name] or { label = stat_name, icon = "+" }
        table.insert(display, {
            label = string.format("%s%d %s", info.icon, stat.value, info.label),
            color = "green",
            sources = string.format("%d talent(s)", stat.count),
            raw = stat,
        })
    end

    for stat_name, stat in pairs(result.percentage_stats) do
        local info = stat_labels[stat_name] or { label = stat_name, icon = "+" }
        if info.is_pct then
            table.insert(display, {
                label = string.format("%s%.1f%% %s", info.icon, stat.value, info.label),
                color = "blue",
                sources = string.format("%d talent(s)", stat.count),
                raw = stat,
            })
        else
            table.insert(display, {
                label = string.format("%s%.2f %s", info.icon, stat.value, info.label),
                color = "blue",
                sources = string.format("%d talent(s)", stat.count),
                raw = stat,
            })
        end
    end

    for stat_name, stat in pairs(result.armor_type_bonuses) do
        local info = stat_labels[stat_name] or { label = stat_name, icon = "+" }
        table.insert(display, {
            label = string.format("%s%.1f%% %s", info.icon, stat.value, info.label),
            color = "orange",
            sources = string.format("%d talent(s)", stat.count),
            raw = stat,
        })
    end

    table.sort(display, function(a, b)
        return a.label < b.label
    end)

    return display
end

-- ═══════════════════════════════════════════════════════════════════════════
-- COMPARING TWO BUILDS
-- ═══════════════════════════════════════════════════════════════════════════

--[[
    compare_builds(result_a, result_b)

    Compares two sets of passive bonuses. Returns the delta:
    {
      stat_name = {
        value_a = ...,
        value_b = ...,
        delta = value_a - value_b,
        direction = "better" | "worse" | "same",
      }
    }
]]
function StatCalculator.compare_builds(result_a, result_b)
    local diff = {}

    local all_keys = {}
    for k in pairs(result_a.flat_stats) do all_keys[k] = true end
    for k in pairs(result_b.flat_stats) do all_keys[k] = true end
    for k in pairs(result_a.percentage_stats) do all_keys[k] = true end
    for k in pairs(result_b.percentage_stats) do all_keys[k] = true end
    for k in pairs(result_a.armor_type_bonuses) do all_keys[k] = true end
    for k in pairs(result_b.armor_type_bonuses) do all_keys[k] = true end

    for stat_name in pairs(all_keys) do
        local val_a = StatCalculator._get_stat_value(result_a, stat_name)
        local val_b = StatCalculator._get_stat_value(result_b, stat_name)
        local delta = val_a - val_b

        local direction = "same"
        if delta > 0.001 then
            direction = "better"
        elseif delta < -0.001 then
            direction = "worse"
        end

        diff[stat_name] = {
            value_a = val_a,
            value_b = val_b,
            delta = delta,
            direction = direction,
        }
    end

    return diff
end

function StatCalculator._get_stat_value(result, stat_name)
    local flat = result.flat_stats[stat_name]
    if flat then return flat.value end

    local pct = result.percentage_stats[stat_name]
    if pct then return pct.value end

    local armor = result.armor_type_bonuses[stat_name]
    if armor then return armor.value end

    return 0
end

-- ═══════════════════════════════════════════════════════════════════════════
-- UTILITIES
-- ═══════════════════════════════════════════════════════════════════════════

function StatCalculator.has_stats(result)
    return result.summary.flat_total > 0
        or result.summary.percentage_total > 0
        or result.summary.armor_total > 0
end

function StatCalculator.get_stat_count(result)
    return result.summary.flat_total + result.summary.percentage_total + result.summary.armor_total
end

-- ═══════════════════════════════════════════════════════════════════════════
-- STAT SOURCES (Stat Source Breakdown)
-- ═══════════════════════════════════════════════════════════════════════════

function StatCalculator.get_stat_sources(result, stat_name)
    local flat = result.flat_stats[stat_name]
    if flat then return flat.sources end

    local pct = result.percentage_stats[stat_name]
    if pct then return pct.sources end

    local armor = result.armor_type_bonuses[stat_name]
    if armor then return armor.sources end

    return {}
end

function StatCalculator.get_all_stat_names(result)
    local names = {}
    for name in pairs(result.flat_stats) do table.insert(names, name) end
    for name in pairs(result.percentage_stats) do table.insert(names, name) end
    for name in pairs(result.armor_type_bonuses) do table.insert(names, name) end
    table.sort(names)
    return names
end

function StatCalculator.get_stat_detail(result, stat_name)
    local stat = result.flat_stats[stat_name]
        or result.percentage_stats[stat_name]
        or result.armor_type_bonuses[stat_name]

    if not stat then return nil end

    local is_flat = result.flat_stats[stat_name] ~= nil
    local is_pct = result.percentage_stats[stat_name] ~= nil

    return {
        name = stat_name,
        value = stat.value,
        is_flat = is_flat,
        is_percentage = is_pct,
        count = stat.count,
        sources = stat.sources,
    }
end

function StatCalculator.print_stats(result)
    mod:echo("[STTM] === Talent Passive Bonuses ===")

    if not StatCalculator.has_stats(result) then
        mod:echo("  (no passive bonuses from talents)")
        return
    end

    for stat_name, stat in pairs(result.flat_stats) do
        mod:echo(string.format("  +%d %s (%d source(s))", stat.value, stat_name, stat.count))
    end

    for stat_name, stat in pairs(result.percentage_stats) do
        mod:echo(string.format("  +%.1f%% %s (%d source(s))", stat.value, stat_name, stat.count))
    end

    for stat_name, stat in pairs(result.armor_type_bonuses) do
        mod:echo(string.format("  +%.1f%% %s (%d source(s))", stat.value, stat_name, stat.count))
    end
end

return StatCalculator