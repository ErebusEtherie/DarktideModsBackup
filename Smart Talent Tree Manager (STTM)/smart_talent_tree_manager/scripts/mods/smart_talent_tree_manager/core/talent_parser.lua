--[[
    TalentParser — STTM talent data parser

    PURPOSE:
    Loads and parses real talent settings from Darktide game data.
    Creates a unified internal TalentNode format for all STTM modules.

    DATA SOURCES (in priority order):
    1. scripts/settings/talents/talent_settings_<class> (primary)
    2. TalentTreeManager API (if available through hooks)
    3. MasterItems talent definitions (fallback)
    4. Cache from mod_data (last resort on load failure)

    COMPATIBILITY:
    - Does NOT conflict with BetterLoadouts (reads the same data, does not change it)
    - Does NOT conflict with NumericUI, CustomHUD, Scoreboard, etc.
    - Conflicts with TalentTreeUX (competitor — no compatibility needed)
    - Uses DMF hook_require to safely intercept module loading
]]

local TalentParser = {}
local mod = get_mod("smart_talent_tree_manager")
local DebugFileLog = mod:io_dofile("smart_talent_tree_manager/scripts/mods/smart_talent_tree_manager/utils/debug_file_log") or { write = function() end }

-- ═══════════════════════════════════════════════════════════════════════════
-- STATE
-- ═══════════════════════════════════════════════════════════════════════════

local cached_trees = {}         -- { archetype = TalentTree }
local node_by_id = {}          -- { node_id = node } — global lookup
local talent_data_hash = nil    -- hash for cache invalidation
local parse_attempts = {}       -- { archetype = attempts_count }
local last_parse_error = nil    -- last parse error
local game_data_loaded = false  -- successful load flag

-- Maximum number of game data load attempts (high for reliability)
local MAX_PARSE_ATTEMPTS = 30
local RETRY_DELAY = 2.0       -- seconds between retries
local retry_timer = 0
local async_hooks_registered = false

-- ═══════════════════════════════════════════════════════════════════════════
-- INITIALIZATION
-- ═══════════════════════════════════════════════════════════════════════════

function TalentParser.initialize()
    if game_data_loaded then
        mod:info("[STTM] TalentParser: Data already loaded via async hooks, skipping re-init")
        return
    end
    mod:info("[STTM] TalentParser: Initializing...")

    cached_trees = {}
    node_by_id = {}
    talent_data_hash = nil
    parse_attempts = {}
    last_parse_error = nil
    game_data_loaded = false

    TalentParser.parse_all_archetypes()
    TalentParser._register_data_watchers()
end

-- ═══════════════════════════════════════════════════════════════════════════
-- PARSING ALL ARCHETYPES
-- ═══════════════════════════════════════════════════════════════════════════

function TalentParser.parse_all_archetypes()
    local archetypes = { "veteran", "zealot", "psyker", "ogryn", "adamant", "broker", "cryptic" }
    local success_count = 0

    for _, archetype in ipairs(archetypes) do
        local tree = TalentParser.parse_archetype(archetype)
        if tree and next(tree.nodes) then
            success_count = success_count + 1
        end
    end

    if success_count == #archetypes then
        game_data_loaded = true
        talent_data_hash = TalentParser._compute_data_hash()
        mod:info("[STTM] TalentParser: All archetypes parsed successfully (hash: " .. tostring(talent_data_hash) .. ")")
    elseif success_count > 0 then
        game_data_loaded = true
        talent_data_hash = TalentParser._compute_data_hash()
        mod:warning("[STTM] TalentParser: Partial parse - " .. success_count .. "/" .. #archetypes .. " archetypes")
    else
        mod:error("[STTM] TalentParser: Failed to parse any archetype data!")
        TalentParser._try_load_from_cache()
    end
end

-- ═══════════════════════════════════════════════════════════════════════════
-- PARSING A SINGLE ARCHETYPE
-- ═══════════════════════════════════════════════════════════════════════════

function TalentParser.parse_archetype(archetype)
    -- Return the cache if it exists
    if cached_trees[archetype] and next(cached_trees[archetype].nodes) then
        return cached_trees[archetype]
    end

    -- Check the attempt limit
    parse_attempts[archetype] = (parse_attempts[archetype] or 0) + 1
    if parse_attempts[archetype] > MAX_PARSE_ATTEMPTS then
        mod:warning("[STTM] TalentParser: Max attempts reached for " .. archetype)
        return cached_trees[archetype] or TalentParser._empty_tree(archetype)
    end

    -- Create an empty tree
    local tree = TalentParser._empty_tree(archetype)

    -- Try to load talent settings
    local talent_settings = TalentParser._load_talent_settings(archetype)

    if talent_settings then
        TalentParser._parse_talent_nodes(tree, talent_settings)
        TalentParser._build_prerequisite_graph(tree)
        TalentParser._classify_nodes(tree)
        TalentParser._compute_talent_budget(tree)

        cached_trees[archetype] = tree
        TalentParser._build_global_node_cache(tree)
        mod:info("[STTM] TalentParser: Parsed " .. archetype .. " - " .. TalentParser._count_nodes(tree) .. " nodes")
    else
        mod:warning("[STTM] TalentParser: No talent data for " .. archetype)
        cached_trees[archetype] = tree
    end

    return tree
end

-- ═══════════════════════════════════════════════════════════════════════════
-- LOADING GAME DATA
-- ═══════════════════════════════════════════════════════════════════════════

function TalentParser._load_talent_settings(archetype)
    -- Strategy 1: Direct require of talent_settings
    local data = TalentParser._try_require_talent_settings(archetype)
    if data then return data end

    -- Strategy 2: Via TalentTreeManager (if another mod hooks it)
    data = TalentParser._try_via_talent_tree_manager(archetype)
    if data then return data end

    -- Strategy 3: Via MasterItems
    data = TalentParser._try_via_master_items(archetype)
    if data then return data end

    -- Strategy 4: Via hook_require (module load interception)
    data = TalentParser._try_via_hook_require(archetype)
    if data then return data end

    last_parse_error = "All strategies failed for " .. archetype
    return nil
end

function TalentParser._try_require_talent_settings(archetype)
    local paths = {
        -- Correct paths (singular "talent", confirmed working by AutoMark/DivisionHUD/uptime)
        "scripts/settings/talent/talent_settings",
        "scripts/settings/ability/archetype_talents/archetype_talents",
        "scripts/settings/archetype/archetypes",
        -- Fallback paths (plural "talents", older game versions)
        string.format("scripts/settings/ability/archetype_talents/archetype_talents_%s", archetype),
        string.format("scripts/settings/talents/talent_settings_%s", archetype),
        string.format("scripts/settings/talents/%s_talent_settings", archetype),
    }

    for _, path in ipairs(paths) do
        local ok, result = pcall(require, path)
        if ok then
            if result and type(result) == "table" then
                -- Try to extract archetype-specific data from global table
                local extracted = TalentParser._extract_archetype_data(result, archetype)
                if extracted then
                    mod:info("[STTM] TalentParser: Loaded via require: " .. path)
                    return extracted
                end
                -- If no archetype-specific extraction, validate as-is
                if TalentParser._validate_talent_data(result) then
                    mod:info("[STTM] TalentParser: Loaded via require (global): " .. path)
                    return result
                end
                mod:warning("[STTM] TalentParser: require succeeded for " .. path .. " but data validation failed")
            else
                mod:debug("[STTM] TalentParser: require succeeded for " .. path .. " but result is not a table (type=" .. type(result) .. ")")
            end
        else
            mod:debug("[STTM] TalentParser: require failed for " .. path .. ": " .. tostring(result))
        end
    end

    return nil
end

function TalentParser._extract_archetype_data(result, archetype)
    -- Strategy A: Direct archetype key (talent_settings[archetype], ArchetypeTalents[archetype])
    local direct = result[archetype]
    if direct and type(direct) == "table" then
        -- Verify it has talent-like content (nested tables)
        local has_talents = false
        for _, v in pairs(direct) do
            if type(v) == "table" then has_talents = true; break end
        end
        if has_talents then return direct end
    end

    -- Strategy B: Archetypes table with .talents subkey (Archetypes[archetype].talents)
    local arch_entry = result[archetype]
    if arch_entry and type(arch_entry) == "table" and arch_entry.talents and type(arch_entry.talents) == "table" then
        return arch_entry.talents
    end

    -- Strategy C: Try sub-archetype names (zealot_2, ogryn_2, etc.)
    for key, value in pairs(result) do
        if type(key) == "string" and type(value) == "table" then
            if string.find(key, archetype) then
                local has_talents = false
                for _, v in pairs(value) do
                    if type(v) == "table" then has_talents = true; break end
                end
                if has_talents then
                    mod:info("[STTM] TalentParser: Found sub-archetype data: " .. key)
                    return value
                end
            end
        end
    end

    return nil
end

function TalentParser._try_via_talent_tree_manager(archetype)
    local ok, result = pcall(function()
        local TTM = rawget(_G, "TalentTreeManager")
        if TTM and TTM.get_talents then
            return TTM.get_talents(archetype)
        end
        return nil
    end)

    if ok and result and type(result) == "table" then
        mod:info("[STTM] TalentParser: Loaded via TalentTreeManager")
        return result
    end

    return nil
end

function TalentParser._try_via_master_items(archetype)
    local ok, result = pcall(function()
        local MasterItems = require("scripts/managers/master_item/master_items")
        if MasterItems and MasterItems.get_items then
            local items = MasterItems:get_items()
            local talents = {}
            for item_name, item_data in pairs(items) do
                if item_data.talent_type and item_data.archetype == archetype then
                    talents[item_name] = item_data
                end
            end
            return next(talents) and talents or nil
        end
        return nil
    end)

    if ok and result then
        mod:info("[STTM] TalentParser: Loaded via MasterItems")
        return result
    end

    return nil
end

function TalentParser._try_via_hook_require(archetype)
    local captured_data = nil

    local paths = {
        "scripts/settings/talent/talent_settings",
        "scripts/settings/ability/archetype_talents/archetype_talents",
        "scripts/settings/archetype/archetypes",
        string.format("scripts/settings/talents/talent_settings_%s", archetype),
    }

    for _, path in ipairs(paths) do
            if mod.hook_require then
                mod:hook_require(path, function(module)
                    if module and type(module) == "table" then
                        local extracted = TalentParser._extract_archetype_data(module, archetype)
                        if extracted then
                            captured_data = extracted
                        else
                            captured_data = module
                        end
                    end
                end)
            end
    end

    if captured_data then
        mod:info("[STTM] TalentParser: Captured via hook_require")
        return captured_data
    end

    return nil
end

function TalentParser._validate_talent_data(data)
    if not data or type(data) ~= "table" then return false end

    local count = 0
    for _, v in pairs(data) do
        count = count + 1
        if type(v) == "table" then
            return true  -- At least one nested table = looks like talent data
        end
    end

    return count > 0
end

-- ═══════════════════════════════════════════════════════════════════════════
-- PARSING NODES
-- ═══════════════════════════════════════════════════════════════════════════

function TalentParser._parse_talent_nodes(tree, talent_settings)
    if not talent_settings then return end

    local _debugged = false
    for talent_id, talent_data in pairs(talent_settings) do
        if type(talent_data) == "table" then
            if not _debugged then
                _debugged = true
                local keys = {}
                for k, v in pairs(talent_data) do
                    local val_type = type(v)
                    if val_type == "table" then
                        local inner = {}
                        for k2, v2 in pairs(v) do
                            inner[#inner + 1] = tostring(k2) .. "=" .. type(v2)
                        end
                        val_type = "table{" .. table.concat(inner, ", ") .. "}"
                    end
                    keys[#keys + 1] = tostring(k) .. " [" .. val_type .. "]"
                end
                mod:info("[STTM] TalentParser DUMP talent_id=" .. tostring(talent_id) .. " keys: " .. table.concat(keys, " | "))
            end
            local node = TalentParser._create_node(talent_id, talent_data, tree.archetype)
            if node then
                tree.nodes[node.id] = node
            end
        end
    end
end

function TalentParser._create_node(talent_id, data, archetype)
    if not data then return nil end

    -- Safe field extraction with fallbacks
    local node = {
        id = tostring(talent_id),
        name = TalentParser._safe_tostring(data.display_name or data.name or talent_id),
        description = TalentParser._safe_tostring(data.description or data.desc or ""),
        icon = TalentParser._safe_tostring(data.icon or data.icon_path or ""),
        tier = tonumber(data.tier) or 0,
        column = tonumber(data.column) or 0,
        row = tonumber(data.row) or 0,
        archetype = archetype,
        prerequisites = {},
        costs = tonumber(data.cost or data.talent_cost) or 1,
        is_blitz = false,
        is_aura = false,
        is_keystone = false,
        stats = {},
        buff_template = TalentParser._safe_tostring(data.buff_template_name or data.buff or ""),
        raw_data = data,  -- keep the original for debugging
    }

    -- Determine the talent type
    TalentParser._detect_talent_type(node, data)

    -- Extract prerequisites
    TalentParser._extract_prerequisites(node, data)

    -- Extract stats
    TalentParser._extract_stats(node, data)

    return node
end

function TalentParser._detect_talent_type(node, data)
    -- Check explicit flags
    if data.talent_type == "blitz" or data.is_blitz or data.blitz then
        node.is_blitz = true
        return
    end
    if data.talent_type == "aura" or data.is_aura or data.aura then
        node.is_aura = true
        return
    end
    if data.talent_type == "keystone" or data.is_keystone or data.keystone then
        node.is_keystone = true
        return
    end

    -- Determine by context
    local name_lower = string.lower(node.name)
    local desc_lower = string.lower(node.description)

    if string.find(name_lower, "blitz") or string.find(desc_lower, "blitz") then
        node.is_blitz = true
    elseif string.find(name_lower, "aura") or string.find(desc_lower, "aura") then
        node.is_aura = true
    elseif string.find(name_lower, "keystone") or string.find(desc_lower, "keystone") then
        node.is_keystone = true
    end
end

function TalentParser._extract_prerequisites(node, data)
    local prereqs = data.prerequisites or data.requires or data.parents or {}

    if type(prereqs) == "table" then
        for _, prereq in ipairs(prereqs) do
            if type(prereq) == "string" or type(prereq) == "number" then
                table.insert(node.prerequisites, tostring(prereq))
            elseif type(prereq) == "table" and prereq.id then
                table.insert(node.prerequisites, tostring(prereq.id))
            end
        end
    elseif type(prereqs) == "string" then
        -- A single comma-separated string
        for prereq in string.gmatch(prereqs, "[^,]+") do
            table.insert(node.prerequisites, string.match(prereq, "^%s*(.-)%s*$"))
        end
    end
end

function TalentParser._extract_stats(node, data)
    local desc_lower = string.lower(node.description or "")
    local is_conditional = string.find(desc_lower, "when ") or string.find(desc_lower, "after ")
        or string.find(desc_lower, "while ") or string.find(desc_lower, "on kill")
        or string.find(desc_lower, "on hit") or string.find(desc_lower, "during ")
        or string.find(desc_lower, "upon ") or string.find(desc_lower, "for each ")
        or string.find(desc_lower, "on dodg") or string.find(desc_lower, "on wound")
        or string.find(desc_lower, "on stagger") or string.find(desc_lower, "on push")
        or string.find(desc_lower, "on block") or string.find(desc_lower, "on suppression")
        or string.find(desc_lower, "cooldown ability") or string.find(desc_lower, "spend toughness")
        or string.find(desc_lower, "losing toughness") or string.find(desc_lower, "at full toughness")
        or string.find(desc_lower, "below ") or string.find(desc_lower, "above ")
        or string.find(desc_lower, "nuncio") or string.find(desc_lower, "scryer")

    -- DIAG: dump first talent's available data keys
    if not TalentParser._stats_diag_done then
        TalentParser._stats_diag_done = true
        local data_keys = {}
        for k, v in pairs(data) do
            local vtype = type(v)
            if vtype == "table" then
                local inner_count = 0
                for _ in pairs(v) do inner_count = inner_count + 1 end
                data_keys[#data_keys+1] = tostring(k) .. "(table," .. inner_count .. ")"
            else
                data_keys[#data_keys+1] = tostring(k) .. "(" .. vtype .. ")"
            end
        end
        mod:info("[STTM] _extract_stats DATA KEYS: " .. table.concat(data_keys, " | "))
        mod:info("[STTM] _extract_stats has stat_buffs=" .. tostring(data.stat_buffs ~= nil) .. " buffs=" .. tostring(data.buffs ~= nil) .. " stat_bonuses=" .. tostring(data.stat_bonuses ~= nil) .. " passive=" .. tostring(type(data.passive)))
    end

    -- Source 1: stat_buffs (skipped if the talent is conditional)
    if not is_conditional and data.stat_buffs and type(data.stat_buffs) == "table" then
        for stat_name, value in pairs(data.stat_buffs) do
            if type(value) == "number" then
                node.stats[stat_name] = {
                    type = stat_name,
                    value = value,
                    is_percentage = TalentParser._is_percentage_stat(stat_name),
                }
            elseif type(value) == "table" then
                node.stats[stat_name] = {
                    type = stat_name,
                    value = value.value or value.modifier or 0,
                    is_percentage = TalentParser._is_percentage_stat(stat_name),
                }
            end
        end
    end

    -- Source 2: buffs (skipped if the talent is conditional)
    if not is_conditional and data.buffs and type(data.buffs) == "table" then
        for _, buff in ipairs(data.buffs) do
            if type(buff) == "table" then
                local stat_name = buff.stat or buff.type
                local value = buff.value or buff.modifier or buff.amount
                if stat_name and value and type(value) == "number" then
                    node.stats[stat_name] = {
                        type = stat_name,
                        value = value,
                        is_percentage = TalentParser._is_percentage_stat(stat_name),
                    }
                end
            end
        end
    end

    -- Source 3: stat_bonuses (always passive)
    if data.stat_bonuses and type(data.stat_bonuses) == "table" then
        for stat_name, value in pairs(data.stat_bonuses) do
            if type(value) == "number" then
                node.stats[stat_name] = {
                    type = stat_name,
                    value = value,
                    is_percentage = TalentParser._is_percentage_stat(stat_name),
                }
            end
        end
    end

    -- Source 4: keywords
    if data.keywords and type(data.keywords) == "table" then
        node.stats.keywords = data.keywords
    end
end

function TalentParser._is_percentage_stat(stat_name)
    if not stat_name then return false end
    local percentage_stats = {
        cooldown_reduction = true,
        crit_chance = true,
        crit_damage = true,
        critical_strike_chance = true,
        critical_strike_damage = true,
        melee_critical_strike_chance = true,
        ranged_critical_strike_chance = true,
        melee_critical_strike_damage = true,
        ranged_critical_strike_damage = true,
        damage_reduction = true,
        power_modifier = true,
        power_level_modifier = true,
        melee_power_level_modifier = true,
        ranged_power_level_modifier = true,
        toughness_damage_reduction = true,
        stamina_regen_modifier = true,
        stamina_regeneration_modifier = true,
        stamina_regeneration_multiplier = true,
        movement_speed_modifier = true,
        rending = true,
        weakspot_damage = true,
        ammo_modifier = true,
        peril_modifier = true,
        carapace_damage = true,
        unarmored_damage = true,
        flak_damage = true,
        maniac_damage = true,
        specialist_damage = true,
        elite_damage = true,
        attack_speed = true,
        melee_attack_speed = true,
        ranged_fire_rate_modifier = true,
        max_health_modifier = true,
        max_toughness_modifier = true,
        toughness_regen_modifier = true,
        toughness_regen_rate_modifier = true,
        toughness_regen_rate_multiplier = true,
        toughness_regen_delay_modifier = true,
        toughness_coherency_regen_rate_modifier = true,
        toughness_coherency_regen_rate_multiplier = true,
        sprint_speed_modifier = true,
        dodge_distance_modifier = true,
        dodge_speed_modifier = true,
        dodge_linger_time_modifier = true,
        coherency_regen_modifier = true,
        reload_speed_modifier = true,
        tactical_reload_speed_modifier = true,
        ammo_max_modifier = true,
        ammo_reserve_modifier = true,
        combat_ability_cooldown_modifier = true,
        warp_charge_speed_modifier = true,
        warp_charge_generation_modifier = true,
        peril_generation_modifier = true,
        peril_accumulation_modifier = true,
        hit_mass_modifier = true,
        impact_modifier = true,
        stagger_duration_modifier = true,
        knockback_power_modifier = true,
        melee_crit_chance_modifier = true,
        ranged_crit_chance_modifier = true,
        bleed_damage_modifier = true,
        burn_damage_modifier = true,
        suppression_resistance_modifier = true,
        unyielding_damage = true,
        unyielding_damage_modifier = true,
        cleave_target_modifier = true,
        cleave_power_modifier = true,
        block_cost_modifier = true,
        block_cost_multiplier = true,
        corruption_damage_taken_modifier = true,
        melee_damage_modifier = true,
        ranged_damage_modifier = true,
        melee_toughness_damage_taken_modifier = true,
        ranged_toughness_damage_taken_modifier = true,
        sprinting_cost_multiplier = true,
        toughness_replenish_multiplier = true,
    }
    return percentage_stats[stat_name] or false
end

-- ═══════════════════════════════════════════════════════════════════════════
-- CLASSIFICATION AND GRAPH
-- ═══════════════════════════════════════════════════════════════════════════

function TalentParser._classify_nodes(tree)
    for node_id, node in pairs(tree.nodes) do
        if node.is_blitz then
            tree.blitz_nodes[node_id] = node
        elseif node.is_aura then
            tree.aura_nodes[node_id] = node
        elseif node.is_keystone then
            tree.keystone_nodes[node_id] = node
        else
            tree.normal_nodes[node_id] = node
        end
    end
end

function TalentParser._build_prerequisite_graph(tree)
    for node_id, node in pairs(tree.nodes) do
        local resolved = {}
        for _, prereq_id in ipairs(node.prerequisites) do
            if tree.nodes[prereq_id] then
                resolved[prereq_id] = tree.nodes[prereq_id]
            end
        end
        node.prerequisites = resolved
    end
end

function TalentParser._compute_talent_budget(tree)
    -- Count the talent budget (how many points max)
    local count = 0
    for _ in pairs(tree.nodes) do
        count = count + 1
    end
    -- Darktide usually has 30+ talents, but the exact number depends on the tree
    tree.talent_points_budget = math.max(30, count)
end

function TalentParser._compute_data_hash()
    local hash = 5381
    for archetype, tree in pairs(cached_trees) do
        for node_id, _ in pairs(tree.nodes) do
            hash = bit.bxor(hash * 33, string.byte(node_id, 1) or 0)
        end
    end
    return bit.band(hash, 0x7FFFFFFF)
end

function TalentParser._count_nodes(tree)
    local count = 0
    for _ in pairs(tree.nodes) do
        count = count + 1
    end
    return count
end

function TalentParser._empty_tree(archetype)
    return {
        archetype = archetype,
        nodes = {},
        blitz_nodes = {},
        aura_nodes = {},
        keystone_nodes = {},
        normal_nodes = {},
        talent_points_budget = 30,
    }
end

function TalentParser._safe_tostring(val)
    if val == nil then return "" end
    if type(val) == "string" then return val end
    return tostring(val)
end

-- ═══════════════════════════════════════════════════════════════════════════
-- FALLBACK: LOADING FROM CACHE
-- ═══════════════════════════════════════════════════════════════════════════

function TalentParser._try_load_from_cache()
    local saved = mod:get("sttm_talent_cache")
    if saved and type(saved) == "table" and saved.trees then
        cached_trees = saved.trees
        talent_data_hash = saved.hash
        mod:info("[STTM] TalentParser: Loaded from cache")
    end
end

function TalentParser._save_to_cache()
    local ok, err = pcall(function()
        mod:set("sttm_talent_cache", {
            trees = cached_trees,
            hash = talent_data_hash,
            timestamp = os.time(),
        })
    end)
    if not ok then
        mod:warning("[STTM] TalentParser: Failed to save cache: " .. tostring(err))
    end
end

-- ═══════════════════════════════════════════════════════════════════════════
-- ASYNC LOADING (deferred loading via hook_require + retry)
-- ═══════════════════════════════════════════════════════════════════════════

function TalentParser._register_async_hooks()
    if async_hooks_registered then return end
    async_hooks_registered = true

    local global_paths = {
        "scripts/settings/talent/talent_settings",
        "scripts/settings/ability/archetype_talents/archetype_talents",
        "scripts/settings/archetype/archetypes",
    }

    for _, path in ipairs(global_paths) do
        if mod.hook_require then
            mod:hook_require(path, function(module)
                local ok_cb, err_cb = pcall(function()
                    if module and type(module) == "table" then
                        mod:info("[STTM] TalentParser: Hook data: " .. path)
                        local archetypes = { "veteran", "zealot", "psyker", "ogryn", "adamant", "broker", "cryptic" }
                        for _, arch in ipairs(archetypes) do
                            local arch_data = TalentParser._extract_archetype_data(module, arch)
                            if arch_data then
                                TalentParser._on_talent_data_loaded(arch, arch_data)
                            end
                        end
                    end
                end)
                if not ok_cb then
                    mod:warning("[STTM] TalentParser: hook_require callback error for " .. path .. ": " .. tostring(err_cb))
                end
            end)
        end
    end
end

function TalentParser._on_talent_data_loaded(archetype, data)
    if cached_trees[archetype] and next(cached_trees[archetype].nodes) then
        return
    end

    local tree = TalentParser._empty_tree(archetype)
    TalentParser._parse_talent_nodes(tree, data)
    TalentParser._build_prerequisite_graph(tree)
    TalentParser._classify_nodes(tree)
    TalentParser._compute_talent_budget(tree)
    cached_trees[archetype] = tree

    if TalentParser._build_global_node_cache then
        TalentParser._build_global_node_cache(tree)
    end

    mod:info("[STTM] TalentParser: Async parsed " .. archetype .. " - " .. TalentParser._count_nodes(tree) .. " nodes")

    TalentParser._check_all_loaded()
end

function TalentParser._check_all_loaded()
    local archetypes = { "veteran", "zealot", "psyker", "ogryn", "adamant", "broker", "cryptic" }
    local all_loaded = true
    for _, archetype in ipairs(archetypes) do
        if not cached_trees[archetype] or not next(cached_trees[archetype].nodes) then
            all_loaded = false
            break
        end
    end
    if all_loaded then
        game_data_loaded = true
        talent_data_hash = TalentParser._compute_data_hash()
        mod:info("[STTM] TalentParser: All archetypes loaded async (hash: " .. tostring(talent_data_hash) .. ")")
        TalentParser._save_to_cache()
    end
end

-- retry() is called from the main mod's update loop
function TalentParser.retry(dt)
    if game_data_loaded then return end

    retry_timer = retry_timer + (dt or 0)
    if retry_timer < RETRY_DELAY then return end
    retry_timer = 0

    local archetypes = { "veteran", "zealot", "psyker", "ogryn", "adamant", "broker", "cryptic" }
    local any_new = false

    for _, archetype in ipairs(archetypes) do
        if not cached_trees[archetype] or not next(cached_trees[archetype].nodes) then
            local tree = TalentParser.parse_archetype(archetype)
            if tree and next(tree.nodes) then
                any_new = true
                mod:info("[STTM] TalentParser: retry succeeded for " .. archetype .. " (" .. TalentParser._count_nodes(tree) .. " nodes)")
            else
                mod:info("[STTM] TalentParser: retry attempt " .. tostring(parse_attempts[archetype]) .. "/" .. MAX_PARSE_ATTEMPTS .. " for " .. archetype)
            end
        end
    end

    if any_new then
        TalentParser._check_all_loaded()
    elseif not game_data_loaded then
        local all_gave_up = true
        for _, arch in ipairs(archetypes) do
            if not cached_trees[arch] or not next(cached_trees[arch].nodes) then
                if (parse_attempts[arch] or 0) < MAX_PARSE_ATTEMPTS then
                    all_gave_up = false
                    break
                end
            end
        end
        if all_gave_up and not game_data_loaded then
            mod:warning("[STTM] TalentParser: All retry attempts exhausted, talent trees will remain empty")
        end
    end
end

-- ═══════════════════════════════════════════════════════════════════════════
-- DATA UPDATE WATCHERS
-- ═══════════════════════════════════════════════════════════════════════════

function TalentParser._register_data_watchers()
    -- Hook into game state changes (reload data when entering a mission)
    local ok, err = pcall(function()
        mod:hook_safe("TalentTree", "init", function(self, ...)
            TalentParser.invalidate_cache()
            TalentParser.parse_all_archetypes()
        end)
    end)
    if not ok then
        mod:warning("[STTM] TalentParser: Could not hook TalentTree.init: " .. tostring(err))
    end
end

-- ═══════════════════════════════════════════════════════════════════════════
-- PUBLIC API
-- ═══════════════════════════════════════════════════════════════════════════

function TalentParser.get_talent_tree(archetype)
    return cached_trees[archetype]
end

function TalentParser._build_global_node_cache(tree)
    for node_id, node in pairs(tree.nodes) do
        node_by_id[node_id] = node
    end
end

function TalentParser.get_node(node_id)
    return node_by_id[node_id]
end

function TalentParser.get_nodes_by_type(archetype, node_type)
    local tree = cached_trees[archetype]
    if not tree then return {} end

    if node_type == "blitz" then return tree.blitz_nodes
    elseif node_type == "aura" then return tree.aura_nodes
    elseif node_type == "keystone" then return tree.keystone_nodes
    else return tree.normal_nodes end
end

function TalentParser.get_tier_nodes(archetype, tier)
    local tree = cached_trees[archetype]
    if not tree then return {} end

    local tier_nodes = {}
    for node_id, node in pairs(tree.nodes) do
        if node.tier == tier then
            tier_nodes[node_id] = node
        end
    end
    return tier_nodes
end

function TalentParser.search_nodes(archetype, query, filters)
    -- Guard: ensure archetype is a string, find correct tree
    if type(archetype) ~= "string" then
        archetype = tostring(archetype)
    end
    if not cached_trees[archetype] or not next(cached_trees[archetype].nodes or {}) then
        -- Try to get real archetype from STTM global
        local real_arch = nil
        local sttm = rawget(_G, "STTM")
        if sttm and sttm.talent_tree_hooks and sttm.talent_tree_hooks.get_current_archetype then
            real_arch = sttm.talent_tree_hooks.get_current_archetype()
            if type(real_arch) ~= "string" then real_arch = nil end
        end
        if real_arch and cached_trees[real_arch] then
            archetype = real_arch
        else
            -- Fallback: find tree with most nodes (likely active archetype)
            local best, best_count = nil, 0
            for arch_name, tree in pairs(cached_trees) do
                local count = 0
                for _ in pairs(tree.nodes or {}) do count = count + 1 end
                if count > best_count then best, best_count = arch_name, count end
            end
            if best then archetype = best end
        end
    end
    DebugFileLog.write("[STTM] search_nodes: final arch=" .. tostring(archetype) .. " type=" .. type(archetype))
    local tree = cached_trees[archetype]
    if not tree then
        DebugFileLog.write("[STTM] search_nodes: no tree for " .. tostring(archetype))
        return {}
    end
    if not tree.nodes or not next(tree.nodes) then
        DebugFileLog.write("[STTM] search_nodes: tree.nodes empty for " .. tostring(archetype))
        return {}
    end

    local results = {}
    local query_lower = string.lower(query or "")
    local node_count = 0
    for _ in pairs(tree.nodes) do node_count = node_count + 1 end
    DebugFileLog.write(string.format("[STTM] search_nodes: searching %d nodes in %s for '%s'", node_count, tostring(archetype), query_lower))
    local sampled = 0
    for node_id, node in pairs(tree.nodes) do
        if sampled < 3 then
            sampled = sampled + 1
            DebugFileLog.write(string.format("[STTM] search_nodes sample[%d]: id=%s name=%s desc=%s",
                sampled, tostring(node_id), tostring(node.name):sub(1,60), tostring(node.description):sub(1,40)))
        end
        local matches = true

        -- Text search
        if query_lower ~= "" then
            local name_match = string.find(string.lower(node.name), query_lower, 1, true) ~= nil
            local desc_match = string.find(string.lower(node.description), query_lower, 1, true) ~= nil
            local id_match = string.find(string.lower(node.id), query_lower, 1, true) ~= nil
            matches = name_match or desc_match or id_match
        end

        -- Filters
        if matches and filters then
            matches = TalentParser._apply_filters(node, filters)
        end

        if matches then
            table.insert(results, node)
        end
    end

    return results
end

function TalentParser._apply_filters(node, filters)
    -- Filter by tier
    if filters.tier and #filters.tier > 0 then
        local tier_match = false
        for _, t in ipairs(filters.tier) do
            if node.tier == t then tier_match = true; break end
        end
        if not tier_match then return false end
    end

    -- Filter by type
    if filters.type and #filters.type > 0 then
        local type_match = false
        for _, t in ipairs(filters.type) do
            if (t == "blitz" and node.is_blitz) or
               (t == "aura" and node.is_aura)or
               (t == "keystone" and node.is_keystone) or
               (t == "normal" and not node.is_blitz and not node.is_aura and not node.is_keystone) then
                type_match = true
                break
            end
        end
        if not type_match then return false end
    end

    -- Filter by stats
    if filters.stats and #filters.stats > 0 then
        local stat_match = false
        for _, stat_filter in ipairs(filters.stats) do
            if node.stats[stat_filter] then
                stat_match = true
                break
            end
        end
        if not stat_match then return false end
    end

    return true
end

function TalentParser.validate_build(selected_nodes, archetype, blitz, aura)
    local tree = cached_trees[archetype]
    if not tree then
        return { valid = false, errors = { "Invalid archetype: " .. tostring(archetype) } }
    end

    local errors = {}
    local warnings = {}
    local point_count = 0

    for _, node_id in ipairs(selected_nodes) do
        local node = tree.nodes[node_id]
        if not node then
            table.insert(errors, "Unknown node: " .. node_id)
        else
            point_count = point_count + node.costs

            -- Check prerequisites
            for prereq_id, _ in pairs(node.prerequisites) do
                local found = false
                for _, selected in ipairs(selected_nodes) do
                    if selected == prereq_id then
                        found = true
                        break
                    end
                end
                if not found then
                    table.insert(errors, string.format("Missing prerequisite: %s for %s", prereq_id, node_id))
                end
            end
        end
    end

    local max_points = tree.talent_points_budget or 30
    if point_count > max_points then
        table.insert(errors, string.format("Too many points: %d (max %d)", point_count, max_points))
    end

    return {
        valid = #errors == 0,
        errors = errors,
        warnings = warnings,
        point_count = point_count,
    }
end

function TalentParser.invalidate_cache()
    cached_trees = {}
    talent_data_hash = nil
    parse_attempts = {}
    game_data_loaded = false
    mod:info("[STTM] TalentParser: Cache invalidated")
end

function TalentParser.get_cache_hash()
    return talent_data_hash
end

function TalentParser.is_data_loaded()
    return game_data_loaded
end

function TalentParser.get_parse_info()
    return {
        game_data_loaded = game_data_loaded,
        hash = talent_data_hash,
        parse_attempts = parse_attempts,
        last_error = last_parse_error,
        cached_archetypes = TalentParser._get_cached_archetypes(),
    }
end

function TalentParser._get_cached_archetypes()
    local result = {}
    for archetype, tree in pairs(cached_trees) do
        result[archetype] = TalentParser._count_nodes(tree)
    end
    return result
end

-- Register async hooks at the very end of file — ALL functions must exist first
TalentParser._register_async_hooks()
mod:info("[STTM] TalentParser: Async hooks registered at module load")

return TalentParser