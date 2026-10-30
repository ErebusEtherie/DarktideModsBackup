--[[
    TalentSimulator — Real-time talent simulation for STTM

    PURPOSE:
    Allows simulating build changes without actually applying them.
    Shows how stats change when toggling talents.

    USAGE:
    local TalentSimulator = require("scripts/mods/smart_talent_tree_manager/core/talent_simulator")

    -- Start simulation
    TalentSimulator.start_simulation()

    -- Toggle a talent (add/remove)
    TalentSimulator.toggle_node("veteran_t2_node1")

    -- Get the stat difference
    local diff = TalentSimulator.get_diff()

    -- Apply the simulation
    TalentSimulator.apply_simulation()
]]

local mod = get_mod("smart_talent_tree_manager")

-- Dependencies from STTM global (single initialized instances)
local function _sttm_mod(name)
    local sttm = rawget(_G, "STTM")
    return sttm and sttm[name] or nil
end

local TalentSimulator = {
    sttm = nil,
    current_build = nil,
    simulated_build = nil,
    stats_current = nil,
    stats_simulated = nil,
    is_simulating = false,
}

function TalentSimulator.initialize(sttm_instance)
    TalentSimulator.sttm = sttm_instance
    mod:info("[STTM] TalentSimulator initialized")
end

function TalentSimulator.on_build_changed(build)
    TalentSimulator.current_build = build
    TalentSimulator.stats_current = nil
    TalentSimulator.stats_simulated = nil
    TalentSimulator.is_simulating = false

    if build then
        TalentSimulator.stats_current = TalentSimulator._calculate(build.talent_ids, build.archetype)
    end
end

function TalentSimulator._calculate(talent_ids, archetype)
    if not talent_ids or not archetype then
        return nil
    end
    local sc = _sttm_mod("stat_calculator")
    if not sc then return nil end
    local ok, result = pcall(function()
        return sc.calculate(talent_ids, archetype)
    end)
    return ok and result or nil
end

-- ═══════════════════════════════════════════════════════════════════════════
-- SIMULATION API
-- ═══════════════════════════════════════════════════════════════════════════

function TalentSimulator.start_simulation(base_build)
    local sttm = rawget(_G, "STTM")
    local clone_fn = sttm and sttm.utils and sttm.utils.clone_build or function(b) return b and { archetype = b.archetype, talent_ids = table.clone(b.talent_ids or {}), blitz = b.blitz, aura = b.aura, timestamp = b.timestamp } or nil end
    TalentSimulator.simulated_build = clone_fn(base_build or TalentSimulator.current_build)
    TalentSimulator.is_simulating = true

    if TalentSimulator.simulated_build then
        TalentSimulator.stats_simulated = TalentSimulator._calculate(
            TalentSimulator.simulated_build.talent_ids,
            TalentSimulator.simulated_build.archetype
        )
    end

    return true
end

function TalentSimulator.cancel_simulation()
    TalentSimulator.simulated_build = nil
    TalentSimulator.stats_simulated = nil
    TalentSimulator.is_simulating = false
    return true
end

function TalentSimulator.apply_simulation()
    if not TalentSimulator.is_simulating then return false end

    TalentSimulator.current_build = TalentSimulator.simulated_build
    TalentSimulator.stats_current = TalentSimulator.stats_simulated
    TalentSimulator.simulated_build = nil
    TalentSimulator.stats_simulated = nil
    TalentSimulator.is_simulating = false

    return true
end

-- ═══════════════════════════════════════════════════════════════════════════
-- NODE TOGGLE (simulate adding/removing a talent)
-- ═══════════════════════════════════════════════════════════════════════════

function TalentSimulator.toggle_node(node_id)
    if not TalentSimulator.current_build then return false end

    local talent_ids = table.clone(TalentSimulator.current_build.talent_ids)
    local found = false
    local new_list = {}

    for _, id in ipairs(talent_ids) do
        if id == node_id then
            found = true
        else
            table.insert(new_list, id)
        end
    end

    if not found then
        table.insert(new_list, node_id)
    end

    TalentSimulator.start_simulation({
        archetype = TalentSimulator.current_build.archetype,
        talent_ids = new_list,
        blitz = TalentSimulator.current_build.blitz,
        aura = TalentSimulator.current_build.aura,
    })

    return true
end

-- ═══════════════════════════════════════════════════════════════════════════
-- STAT RETRIEVAL
-- ═══════════════════════════════════════════════════════════════════════════

function TalentSimulator.get_current_stats()
    return TalentSimulator.stats_current
end

function TalentSimulator.get_simulated_stats()
    return TalentSimulator.stats_simulated
end

function TalentSimulator.get_diff()
    if not TalentSimulator.stats_current or not TalentSimulator.stats_simulated then
        return nil
    end

    local function flatten_stats(stats_obj)
        local flat = {}
        local cat_map = {
            flat_stats = "flat",
            percentage_stats = "pct",
            armor_type_bonuses = "armor",
        }
        for cat_key, cat_type in pairs(cat_map) do
            local cat = stats_obj[cat_key]
            if cat and type(cat) == "table" then
                for stat_name, entry in pairs(cat) do
                    if type(entry) == "table" and entry.value ~= nil then
                        flat[stat_name] = {
                            value = entry.value,
                            type = cat_type,
                            count = entry.count or 1,
                        }
                    end
                end
            end
        end
        return flat
    end

    local flat_cur = flatten_stats(TalentSimulator.stats_current)
    local flat_sim = flatten_stats(TalentSimulator.stats_simulated)

    local diff = {}
    local all_keys = {}
    for k in pairs(flat_cur) do all_keys[k] = true end
    for k in pairs(flat_sim) do all_keys[k] = true end

    for key in pairs(all_keys) do
        local cur_entry = flat_cur[key]
        local sim_entry = flat_sim[key]
        local cur_val = cur_entry and cur_entry.value or 0
        local sim_val = sim_entry and sim_entry.value or 0

        if cur_val ~= sim_val then
            diff[key] = {
                current = cur_val,
                simulated = sim_val,
                change = sim_val - cur_val,
                type = cur_entry and cur_entry.type or sim_entry and sim_entry.type or "unknown",
                count_cur = cur_entry and cur_entry.count or 0,
                count_sim = sim_entry and sim_entry.count or 0,
            }
        end
    end

    return diff
end

function TalentSimulator.is_active()
    return TalentSimulator.is_simulating
end

-- ═══════════════════════════════════════════════════════════════════════════
-- GRAPHICAL DISPLAY (for overlay)
-- ═══════════════════════════════════════════════════════════════════════════

function TalentSimulator.get_display_lines()
    if not TalentSimulator.stats_current then
        return { { text = "No build data", color = { 255, 255, 255 } } }
    end

    local lines = {}

    -- Title
    table.insert(lines, { text = "PASSIVE TALENT BONUSES", is_header = true })

    if TalentSimulator.is_simulating and TalentSimulator.stats_simulated then
        table.insert(lines, { text = "SIMULATION ACTIVE", is_warning = true })
    end

    -- Sort stats by category
    local categories = {
        { key = "health", label = "Health", color = { 255, 80, 80 } },
        { key = "toughness", label = "Toughness", color = { 80, 160, 255 } },
        { key = "critical_chance", label = "Critical Chance", color = { 255, 200, 80 } },
        { key = "weak_spot", label = "Weak Spot", color = { 255, 150, 50 } },
        { key = "ammo_reserve", label = "Ammo Reserve", color = { 200, 200, 200 } },
    }

    local max_label_width = 0
    local max_value_width = 0
    for _, cat in ipairs(categories) do
        local val = TalentSimulator.stats_current[cat.key] or 0
        if val ~= 0 then
            max_label_width = math.max(max_label_width, utf8.len(cat.label))
            max_value_width = math.max(max_value_width, utf8.len(tostring(val)))
        end
    end

    for _, cat in ipairs(categories) do
        local val = TalentSimulator.stats_current[cat.key] or 0
        if val ~= 0 then
            local diff_text = ""
            if TalentSimulator.is_simulating and TalentSimulator.stats_simulated then
                local sim_val = TalentSimulator.stats_simulated[cat.key] or 0
                local change = sim_val - val
                if change ~= 0 then
                    local sign = change > 0 and "+" or ""
                    diff_text = " (" .. sign .. tostring(change) .. ")"
                end
            end

            table.insert(lines, {
                label = cat.label,
                value = tostring(val),
                diff = diff_text,
                color = cat.color,
            })
        end
    end

    -- Weapon stats
    local weapon_stats = {
        { key = "melee_damage", label = "Melee Damage", color = { 255, 100, 100 } },
        { key = "ranged_damage", label = "Ranged Damage", color = { 100, 150, 255 } },
    }

    local has_weapon = false
    for _, ws in ipairs(weapon_stats) do
        if TalentSimulator.stats_current[ws.key] then
            if not has_weapon then
                table.insert(lines, { text = "WEAPON BONUSES", is_subheader = true })
                has_weapon = true
            end
            table.insert(lines, {
                label = ws.label,
                value = tostring(TalentSimulator.stats_current[ws.key]) .. "%",
                color = ws.color,
            })
        end
    end

    return lines
end

-- ═══════════════════════════════════════════════════════════════════════════
-- HELPERS
-- ═══════════════════════════════════════════════════════════════════════════

return TalentSimulator