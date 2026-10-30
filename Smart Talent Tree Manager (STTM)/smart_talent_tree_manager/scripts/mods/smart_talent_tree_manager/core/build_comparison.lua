local BuildComparison = {}
local mod = get_mod("smart_talent_tree_manager")

local function _sttm_ref()
    return rawget(_G, "STTM")
end

local function SCcall(obj, method, ...)
    if not obj or not method then return nil end
    local fn = obj[method]
    if not fn then return nil end
    local ok, result = pcall(fn, obj, ...)
    return ok and result or nil
end

local STTM_ref = nil

-- cached comparison result (dirty flag)
local cached_result = nil
local cached_build_a_hash = nil
local cached_build_b_hash = nil

function BuildComparison.initialize(sttm)
    STTM_ref = sttm
    mod:info("[STTM] BuildComparison initialized")
end

function BuildComparison.invalidate_cache()
    cached_result = nil
    cached_build_a_hash = nil
    cached_build_b_hash = nil
end

--[[
    compare(build_a, build_b)

    Compares two builds at the talent and stat level.
    Returns:
    {
        archetype = "veteran",
        talent_diff = {
            added = { { id, name, tier, description }, ... },
            removed = { ... },
            unchanged_count = N,
        },
        stat_diff = {
            flat_stats = { stat_name = { value_a, value_b, delta, direction }, ... },
            percentage_stats = { ... },
            armor_type_bonuses = { ... },
            summary = { added = N, removed = N, changed = N },
        },
        build_a = { archetype, talent_ids (count), blitz, aura },
        build_b = { ... },
    }
]]
function BuildComparison.compare(build_a, build_b)
    if not build_a or not build_b then return nil end

    local hash_a = BuildComparison._hash_build(build_a)
    local hash_b = BuildComparison._hash_build(build_b)

    if cached_result and cached_build_a_hash == hash_a and cached_build_b_hash == hash_b then
        return cached_result
    end

    local archetype = build_a.archetype or build_b.archetype

    local talent_diff = BuildComparison._compare_talents(build_a.talent_ids or {}, build_b.talent_ids or {}, archetype)
    local stat_result = BuildComparison._compare_stats(build_a, build_b)

    local result = {
        archetype = archetype,
        talent_diff = talent_diff,
        stat_diff = stat_result,
        build_a = {
            archetype = build_a.archetype,
            talent_count = #(build_a.talent_ids or {}),
            blitz = build_a.blitz,
            aura = build_a.aura,
        },
        build_b = {
            archetype = build_b.archetype,
            talent_count = #(build_b.talent_ids or {}),
            blitz = build_b.blitz,
            aura = build_b.aura,
        },
    }

    cached_result = result
    cached_build_a_hash = hash_a
    cached_build_b_hash = hash_b

    return result
end

function BuildComparison._hash_build(build)
    if not build then return "" end
    return tostring(build.archetype) .. "|" .. table.concat(build.talent_ids or {}, ",")
end

function BuildComparison._compare_talents(ids_a, ids_b, archetype)
    local sttm = _sttm_ref()
    local tree = sttm and sttm.talent_parser and sttm.talent_parser.get_talent_tree(archetype) or nil

    local set_a = {}
    for _, id in ipairs(ids_a) do set_a[id] = true end

    local added = {}
    local removed = {}
    local unchanged_count = 0

    for _, id in ipairs(ids_b) do
        if set_a[id] then
            unchanged_count = unchanged_count + 1
            set_a[id] = nil
        else
            local node = tree and tree.nodes and tree.nodes[id]
            table.insert(added, {
                id = id,
                name = node and node.name or id,
                tier = node and node.tier,
                description = node and node.description,
            })
        end
    end

    for id in pairs(set_a) do
        local node = tree and tree.nodes and tree.nodes[id]
        table.insert(removed, {
            id = id,
            name = node and node.name or id,
            tier = node and node.tier,
            description = node and node.description,
        })
    end

    table.sort(added, function(a, b) return (a.tier or 0) < (b.tier or 0) end)
    table.sort(removed, function(a, b) return (a.tier or 0) < (b.tier or 0) end)

    return {
        added = added,
        removed = removed,
        unchanged_count = unchanged_count,
    }
end

function BuildComparison._compare_stats(build_a, build_b)
    local sttm = _sttm_ref()
    local sc = sttm and sttm.stat_calculator or nil
    local stats_a = sc and SCcall(sc, "calculate", build_a.talent_ids, build_a.archetype) or nil
    local stats_b = sc and SCcall(sc, "calculate", build_b.talent_ids, build_b.archetype) or nil

    if not stats_a or not stats_b then
        return {
            flat_stats = {},
            percentage_stats = {},
            armor_type_bonuses = {},
            summary = { added = 0, removed = 0, changed = 0 },
        }
    end

    local flat_stats, pct_stats, armor_stats = {}, {}, {}
    local added_count, removed_count, changed_count = 0, 0, 0

    local function process_category(cat_a, cat_b, target, category_type)
        local all_keys = {}
        for k in pairs(cat_a or {}) do all_keys[k] = true end
        for k in pairs(cat_b or {}) do all_keys[k] = true end

        for stat_name in pairs(all_keys) do
            local val_a = (cat_a[stat_name] and cat_a[stat_name].value) or 0
            local val_b = (cat_b[stat_name] and cat_b[stat_name].value) or 0
            local delta = val_b - val_a

            local direction = "same"
            if delta > 0.001 then
                direction = "better"
                added_count = added_count + 1
            elseif delta < -0.001 then
                direction = "worse"
                removed_count = removed_count + 1
            else
                changed_count = changed_count + 1
            end

            target[stat_name] = {
                value_a = val_a,
                value_b = val_b,
                delta = delta,
                direction = direction,
            }
        end
    end

    process_category(stats_a.flat_stats, stats_b.flat_stats, flat_stats, "flat")
    process_category(stats_a.percentage_stats, stats_b.percentage_stats, pct_stats, "percentage")
    process_category(stats_a.armor_type_bonuses, stats_b.armor_type_bonuses, armor_stats, "armor")

    return {
        flat_stats = flat_stats,
        percentage_stats = pct_stats,
        armor_type_bonuses = armor_stats,
        summary = {
            added = added_count,
            removed = removed_count,
            changed = changed_count,
        },
    }
end

--[[
    format_for_display(comparison_result)

    Returns a list of strings for display in the UI:
    {
        header = "Build Comparison: Build A vs Build B",
        build_info = {
            a = "Veteran | 25 talents | Blitz: frag | Aura: toughness",
            b = "Veteran | 27 talents | Blitz: shredder | Aura: toughness",
        },
        talent_changes = {
            { type = "added",   tier = 2, name = "Duty & Honour",    id = "..." },
            { type = "removed", tier = 3, name = "Field Improvisation", id = "..." },
        },
        stat_changes = {
            { label = "+25 Health",       delta = "+25",  direction = "better" },
            { label = "+10% CDR",          delta = "-5%",  direction = "worse" },
            { label = "+10% Flak Damage",  delta = "0",    direction = "same" },
        },
        summary = "3 talents added, 2 removed, 20 unchanged | 5 stats changed"
    }
]]
function BuildComparison.format_for_display(result)
    if not result then return nil end

    local display = {
        header = "Build Comparison",
        build_info = {
            a = string.format("%s | %d talents | Blitz: %s | Aura: %s",
                tostring(result.build_a.archetype or "?"),
                result.build_a.talent_count or 0,
                tostring(result.build_a.blitz or "none"),
                tostring(result.build_a.aura or "none")),
            b = string.format("%s | %d talents | Blitz: %s | Aura: %s",
                tostring(result.build_b.archetype or "?"),
                result.build_b.talent_count or 0,
                tostring(result.build_b.blitz or "none"),
                tostring(result.build_b.aura or "none")),
        },
        talent_changes = {},
        stat_changes = {},
    }

    -- Talent changes
    for _, node in ipairs(result.talent_diff.added or {}) do
        table.insert(display.talent_changes, {
            type = "added",
            tier = node.tier or 0,
            name = node.name or node.id,
            id = node.id,
        })
    end
    for _, node in ipairs(result.talent_diff.removed or {}) do
        table.insert(display.talent_changes, {
            type = "removed",
            tier = node.tier or 0,
            name = node.name or node.id,
            id = node.id,
        })
    end
    table.sort(display.talent_changes, function(a, b)
        if a.type ~= b.type then return a.type == "removed" end
        return a.tier < b.tier
    end)

    -- Stat changes
    for stat_name, stat in pairs(result.stat_diff.flat_stats or {}) do
        table.insert(display.stat_changes, {
            label = string.format("%+g %s", stat.value_b, stat_name),
            delta = string.format("%+g", stat.delta),
            direction = stat.direction,
            stat_name = stat_name,
        })
    end
    for stat_name, stat in pairs(result.stat_diff.percentage_stats or {}) do
        table.insert(display.stat_changes, {
            label = string.format("%+g%% %s", stat.value_b, stat_name),
            delta = string.format("%+g%%", stat.delta),
            direction = stat.direction,
            stat_name = stat_name,
        })
    end
    for stat_name, stat in pairs(result.stat_diff.armor_type_bonuses or {}) do
        table.insert(display.stat_changes, {
            label = string.format("%+g%% %s", stat.value_b, stat_name),
            delta = string.format("%+g%%", stat.delta),
            direction = stat.direction,
            stat_name = stat_name,
        })
    end

    local td = result.talent_diff
    display.summary = string.format("%d added, %d removed, %d unchanged | %d stats changed",
        #(td.added or {}),
        #(td.removed or {}),
        td.unchanged_count or 0,
        result.stat_diff.summary and (result.stat_diff.summary.added + result.stat_diff.summary.removed) or 0)

    return display
end

function BuildComparison.get_current_vs_previous()
    if not STTM_ref then return nil end

    local current = SCcall(STTM_ref, "get_current_build")
    if not current then return nil end

    local previous = SCcall(STTM_ref, "get_previous_build")
    if not previous then
        local sttm = _sttm_ref()
        local bh = sttm and sttm.build_history
        previous = bh and SCcall(bh, "get_current") or nil
    end
    if not previous then return nil end

    return BuildComparison.compare(previous, current)
end

function BuildComparison.get_current_vs_simulated(sim_build)
    if not STTM_ref then return nil end

    local current = SCcall(STTM_ref, "get_current_build")
    if not current or not sim_build then return nil end

    return BuildComparison.compare(current, sim_build)
end

function BuildComparison.has_comparison()
    return cached_result ~= nil
end

function BuildComparison.get_cached_result()
    return cached_result
end

return BuildComparison