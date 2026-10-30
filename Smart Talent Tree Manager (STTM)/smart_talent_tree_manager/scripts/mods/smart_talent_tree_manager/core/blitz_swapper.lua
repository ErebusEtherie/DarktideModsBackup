local BlitzSwapper = {}
local mod = get_mod("smart_talent_tree_manager")

local function _tp()
    local sttm = rawget(_G, "STTM")
    return sttm and sttm.talent_parser or nil
end
local compatibility_cache = {}
local dependents_cache = {}  -- { archetype = { node_id = true/false } }

function BlitzSwapper.initialize()
    mod:info("[STTM] BlitzSwapper: Initializing...")
end

function BlitzSwapper.compute_minimal_respec(current_nodes, target_blitz, archetype)
    local tp = _tp()
    if not tp then return { success = false, error = "TalentParser not available" } end
    local tree = tp.get_talent_tree(archetype)
    if not tree then
        return { success = false, error = "Invalid archetype" }
    end

    if not tree.blitz_nodes[target_blitz] then
        return { success = false, error = "Invalid target blitz: " .. tostring(target_blitz) }
    end

    local current_set = {}
    for _, node_id in ipairs(current_nodes) do
        current_set[node_id] = true
    end

    local target_nodes = BlitzSwapper._get_recommended_nodes_for_blitz(target_blitz, archetype, current_set)

    local nodes_to_remove = {}
    local nodes_to_add = {}

    for node_id, _ in pairs(current_set) do
        local node = tree.nodes[node_id]
        if node and not node.is_blitz then
            if not target_nodes[node_id] then
                table.insert(nodes_to_remove, node_id)
            end
        end
    end

    for node_id, _ in pairs(target_nodes) do
        if not current_set[node_id] then
            table.insert(nodes_to_add, node_id)
        end
    end

    nodes_to_remove = BlitzSwapper._sort_remove_order(nodes_to_remove, tree, archetype)
    nodes_to_add = BlitzSwapper._sort_add_order(nodes_to_add, tree)

    local total_operations = #nodes_to_remove + #nodes_to_add

    return {
        success = true,
        nodes_to_remove = nodes_to_remove,
        nodes_to_add = nodes_to_add,
        total_operations = total_operations,
        target_blitz = target_blitz,
    }
end

function BlitzSwapper._get_recommended_nodes_for_blitz(blitz_id, archetype, current_set)
    local tp = _tp()
    if not tp then return {} end
    local tree = tp.get_talent_tree(archetype)
    if not tree then return {} end

    local recommended = {}

    local blitz_node = tree.blitz_nodes[blitz_id]
    if blitz_node then
        recommended[blitz_id] = true
        for prereq_id, _ in pairs(blitz_node.prerequisites) do
            recommended[prereq_id] = true
        end
    end

    local core_tiers = { 2, 3, 4, 5 }
    for _, tier in ipairs(core_tiers) do
        local tp_local = _tp()
        local tier_nodes = tp_local and tp_local.get_tier_nodes(archetype, tier) or {}
        for node_id, node in pairs(tier_nodes) do
            if not node.is_keystone then
                local has_prereqs = true
                for prereq_id, _ in pairs(node.prerequisites) do
                    if not recommended[prereq_id] then
                        has_prereqs = false
                        break
                    end
                end
                if has_prereqs and node.costs <= 2 then
                    recommended[node_id] = true
                end
            end
        end
    end

    local keystone_nodes = tp.get_nodes_by_type(archetype, "keystone")
    local keystone_count = 0
    for node_id, node in pairs(keystone_nodes) do
        if current_set and current_set[node_id] then
            recommended[node_id] = true
            keystone_count = keystone_count + 1
        end
    end

    return recommended
end

function BlitzSwapper._sort_remove_order(node_ids, tree, archetype)
    local sorted = {}
    for _, node_id in ipairs(node_ids) do
        local node = tree.nodes[node_id]
        if node then
            table.insert(sorted, {
                id = node_id,
                tier = node.tier or 0,
                has_dependents = BlitzSwapper._has_dependents(node_id, tree, archetype),
            })
        end
    end

    table.sort(sorted, function(a, b)
        if a.has_dependents ~= b.has_dependents then
            return not a.has_dependents
        end
        return a.tier > b.tier
    end)

    local result = {}
    for _, item in ipairs(sorted) do
        table.insert(result, item.id)
    end
    return result
end

function BlitzSwapper._sort_add_order(node_ids, tree)
    local sorted = {}
    for _, node_id in ipairs(node_ids) do
        local node = tree.nodes[node_id]
        if node then
            table.insert(sorted, {
                id = node_id,
                tier = node.tier or 0,
                prereq_count = BlitzSwapper._count_prerequisites(node_id, tree),
            })
        end
    end

    table.sort(sorted, function(a, b)
        if a.prereq_count ~= b.prereq_count then
            return a.prereq_count < b.prereq_count
        end
        return a.tier < b.tier
    end)

    local result = {}
    for _, item in ipairs(sorted) do
        table.insert(result, item.id)
    end
    return result
end

function BlitzSwapper._build_dependents_cache(archetype, tree)
    if dependents_cache[archetype] then return end

    local deps = {}
    for node_id, node in pairs(tree.nodes) do
        deps[node_id] = false
    end

    for other_id, other_node in pairs(tree.nodes) do
        for prereq_id, _ in pairs(other_node.prerequisites) do
            if deps[prereq_id] ~= nil then
                deps[prereq_id] = true
            end
        end
    end

    dependents_cache[archetype] = deps
end

function BlitzSwapper._has_dependents(node_id, tree, archetype)
    if archetype then
        BlitzSwapper._build_dependents_cache(archetype, tree)
        return dependents_cache[archetype][node_id] or false
    end

    for other_id, other_node in pairs(tree.nodes) do
        if other_id ~= node_id then
            for prereq_id, _ in pairs(other_node.prerequisites) do
                if prereq_id == node_id then
                    return true
                end
            end
        end
    end
    return false
end

function BlitzSwapper._count_prerequisites(node_id, tree)
    local node = tree.nodes[node_id]
    if not node then return 0 end
    local count = 0
    for _ in pairs(node.prerequisites) do
        count = count + 1
    end
    return count
end

function BlitzSwapper.compute_compatibility(blitz_a, blitz_b, archetype)
    local cache_key = string.format("%s_%s_%s", archetype, blitz_a, blitz_b)
    if compatibility_cache[cache_key] then
        return compatibility_cache[cache_key]
    end

    local tp_local2 = _tp()
    local tree = tp_local2 and tp_local2.get_talent_tree(archetype) or nil
    if not tree then return nil end

    local nodes_a = BlitzSwapper._get_recommended_nodes_for_blitz(blitz_a, archetype)
    local nodes_b = BlitzSwapper._get_recommended_nodes_for_blitz(blitz_b, archetype)

    local shared = {}
    local only_a = {}
    local only_b = {}

    for node_id, _ in pairs(nodes_a) do
        if nodes_b[node_id] then
            shared[node_id] = true
        else
            only_a[node_id] = true
        end
    end

    for node_id, _ in pairs(nodes_b) do
        if not nodes_a[node_id] then
            only_b[node_id] = true
        end
    end

    local result = {
        shared = shared,
        only_a = only_a,
        only_b = only_b,
        shared_count = BlitzSwapper._table_size(shared),
        only_a_count = BlitzSwapper._table_size(only_a),
        only_b_count = BlitzSwapper._table_size(only_b),
    }

    compatibility_cache[cache_key] = result
    return result
end

function BlitzSwapper.get_all_compatibility(archetype)
    local tp_local3 = _tp()
    local tree = tp_local3 and tp_local3.get_talent_tree(archetype) or nil
    if not tree then return {} end

    local blitz_ids = {}
    for blitz_id, _ in pairs(tree.blitz_nodes) do
        table.insert(blitz_ids, blitz_id)
    end

    local matrix = {}
    for i, a in ipairs(blitz_ids) do
        matrix[a] = {}
        for j, b in ipairs(blitz_ids) do
            if i == j then
                matrix[a][b] = { shared_count = 0, only_a_count = 0, only_b_count = 0 }
            else
                matrix[a][b] = BlitzSwapper.compute_compatibility(a, b, archetype)
            end
        end
    end

    return matrix
end

function BlitzSwapper.apply_operations(operations, tree)
    if not operations then return false end

    local applied = 0
    local errors = {}

    for _, op in ipairs(operations) do
        if op.type == "remove" then
            local success = BlitzSwapper._remove_talent_node(op.node_id, tree)
            if success then
                applied = applied + 1
            else
                table.insert(errors, "Failed to remove: " .. op.node_id)
            end
        elseif op.type == "add" then
            local success = BlitzSwapper._add_talent_node(op.node_id, tree)
            if success then
                applied = applied + 1
            else
                table.insert(errors, "Failed to add: " .. op.node_id)
            end
        end
    end

    return {
        success = #errors == 0,
        applied = applied,
        errors = errors,
    }
end

function BlitzSwapper._remove_talent_node(node_id, tree)
    local ok, err = pcall(function()
        local sttm = rawget(_G, "STTM")
        local th = sttm and sttm.talent_tree_hooks
        if th and th.remove_talent then
            th.remove_talent(node_id)
            return true
        end
        return false
    end)
    return ok
end

function BlitzSwapper._add_talent_node(node_id, tree)
    local ok, err = pcall(function()
        local sttm = rawget(_G, "STTM")
        local th = sttm and sttm.talent_tree_hooks
        if th and th.add_talent then
            th.add_talent(node_id)
            return true
        end
        return false
    end)
    return ok
end

function BlitzSwapper._table_size(t)
    local c = 0
    for _ in pairs(t) do c = c + 1 end
    return c
end

function BlitzSwapper.invalidate_cache()
    compatibility_cache = {}
end

return BlitzSwapper