local mod = get_mod("SimpleBuffFilter"); if not mod then return {} end
mod.talent_index = mod.talent_index or {}
local M = mod.talent_index
mod._talent_index = mod._talent_index or nil

local TalentBuilderViewSettings = require("scripts/ui/views/talent_builder_view/talent_builder_view_settings")
local NODE_SETTINGS = TalentBuilderViewSettings and TalentBuilderViewSettings.settings_by_node_type or {}
local DEFAULT_GRADIENT = "content/ui/textures/color_ramps/talent_default"

-- These node types expose actual talent artwork suitable for DMF's native dropdown icon pass.
-- Stat/iconic/start nodes can use frame textures as node.icon, so leave those text-only.
local ICON_NODE_TYPES = {
    default = true,
    ability = true,
    ability_modifier = true,
    aura = true,
    aura_modifier = true,
    keystone = true,
    keystone_modifier = true,
    tactical = true,
    tactical_modifier = true,
    broker_stimm = true,
}

local function _add_template_candidate(index, template_name, record, evidence)
    if type(template_name) ~= "string" or template_name == "" then return end
    local bucket = index.by_template[template_name]
    if not bucket then bucket = {}; index.by_template[template_name] = bucket end
    for i = 1, #bucket do
        local existing = bucket[i]
        if existing.archetype == record.archetype and existing.talent_id == record.talent_id then
            if evidence < existing.evidence then existing.evidence = evidence end
            return
        end
    end
    bucket[#bucket + 1] = {
        archetype = record.archetype, talent_id = record.talent_id, evidence = evidence, record = record,
    }
end

local function _collect_recursive_buff_refs(value, out, seen, depth)
    if depth <= 0 or type(value) ~= "table" or seen[value] then return end
    seen[value] = true
    for key, child in pairs(value) do
        if key == "buff_template_name" and type(child) == "string" then
            out[child] = true
        elseif key == "buff_template_names" and type(child) == "table" then
            for _, template_name in pairs(child) do
                if type(template_name) == "string" then out[template_name] = true end
            end
        elseif type(child) == "table" then
            _collect_recursive_buff_refs(child, out, seen, depth - 1)
        end
    end
end

local function _talent_bank(archetype)
    local talents_file = require(("scripts/settings/ability/archetype_talents/talents/%s_talents"):format(archetype))
    return talents_file and (talents_file.talents or talents_file.talents_by_name or talents_file.Talents or talents_file)
end

local function _layout_for(archetype)
    local archetype_data = require(("scripts/settings/archetype/archetypes/%s_archetype"):format(archetype))
    local path = archetype_data and archetype_data.talent_layout_file_path
    return path and require(path) or nil
end

local function _sorted_keys(t)
    local keys = {}
    for key in pairs(t or {}) do if type(key) == "string" then keys[#keys + 1] = key end end
    table.sort(keys)
    return keys
end

local function _build_layout_records(index, archetype, layout)
    local nodes = layout and layout.nodes
    if type(nodes) ~= "table" then return end

    index.tree_talents[archetype] = index.tree_talents[archetype] or {}
    index.tree_loc_keys[archetype] = index.tree_loc_keys[archetype] or {}
    index.tree_records_by_loc[archetype] = index.tree_records_by_loc[archetype] or {}
    local tree_talents = index.tree_talents[archetype]
    local tree_loc_keys = index.tree_loc_keys[archetype]
    local tree_records_by_loc = index.tree_records_by_loc[archetype]
    local node_by_id = {}
    for i = 1, #nodes do
        local node = nodes[i]
        if type(node) == "table" and type(node.widget_name) == "string" then node_by_id[node.widget_name] = node end
    end
    for i = 1, #nodes do
        local node = nodes[i]
        local talent_id = type(node) == "table" and node.talent
        local record = type(talent_id) == "string" and index.by_talent[talent_id]
        if type(talent_id) == "string" then
            tree_talents[talent_id] = true
        end
        if record and record.archetype == archetype then
            -- Keep the broader talent bank for runtime fallback resolution, but mark actual
            -- talent-tree membership separately for conservative static cataloguing.
            record.in_tree = true
            if type(record.display_name) == "string" then
                tree_loc_keys[record.display_name] = true
            end
            record.node_id = node.widget_name
            record.node_type = node.type

            local node_type = type(node.type) == "string" and node.type or "default"
            local node_settings = NODE_SETTINGS[node_type] or NODE_SETTINGS.default or {}
            local definition = record.definition
            local icon = node.icon

            if type(icon) ~= "string" or icon == "" then
                icon = definition and (definition.icon or definition.large_icon or definition.hud_icon) or nil
            end

            if ICON_NODE_TYPES[node_type] and type(icon) == "string" and icon ~= "" then
                record.layout_icon = icon
                record.icon_gradient = definition and (definition.gradient or definition.gradient_map)
                    or node_settings.gradient_map
                    or DEFAULT_GRADIENT
            end

            -- Dropdown identity is group + localisation. If multiple tree talents collapse to
            -- the same localisation but disagree on presentation, omit the icon rather than
            -- showing an arbitrary talent variant.
            if type(record.display_name) == "string" then
                local existing = tree_records_by_loc[record.display_name]

                if existing == nil then
                    tree_records_by_loc[record.display_name] = record
                elseif existing ~= false and existing ~= record then
                    local same_presentation = existing.layout_icon == record.layout_icon
                        and existing.icon_gradient == record.icon_gradient

                    if not same_presentation then
                        tree_records_by_loc[record.display_name] = false
                    end
                end
            end

            record.parents, record.children = {}, {}
            for _, parent_id in ipairs(node.parents or {}) do
                local parent = node_by_id[parent_id]
                if parent and type(parent.talent) == "string" then record.parents[#record.parents + 1] = parent.talent end
            end
            for _, child_id in ipairs(node.children or {}) do
                local child = node_by_id[child_id]
                if child and type(child.talent) == "string" then record.children[#record.children + 1] = child.talent end
            end
        end
    end
end

function M.build()
    if mod._talent_index then return mod._talent_index end
    local index = {
        by_talent = {},
        by_template = {},
        archetypes = {},
        tree_talents = {},
        tree_loc_keys = {},
        tree_records_by_loc = {},
    }
    local UiSettings = require("scripts/settings/ui/ui_settings")
    local archetypes = _sorted_keys(UiSettings and UiSettings.archetype_font_icon or {})
    for i = 1, #archetypes do
        local archetype = archetypes[i]
        local bank = _talent_bank(archetype)
        index.archetypes[#index.archetypes + 1] = archetype
        if type(bank) == "table" then
            local talent_ids = _sorted_keys(bank)
            for j = 1, #talent_ids do
                local talent_id, def = talent_ids[j], bank[talent_ids[j]]
                if type(def) == "table" then
                    local record = { archetype = archetype, talent_id = talent_id, display_name = def.display_name,
                        icon = def.icon, definition = def, declared_templates = {} }
                    index.by_talent[talent_id] = record
                    local passive = def.passive
                    if type(passive) == "table" then
                        if type(passive.buff_template_name) == "string" then
                            record.declared_templates[passive.buff_template_name] = "passive"
                            _add_template_candidate(index, passive.buff_template_name, record, 1)
                        end
                        if type(passive.buff_template_names) == "table" then
                            for _, template_name in pairs(passive.buff_template_names) do
                                if type(template_name) == "string" then
                                    record.declared_templates[template_name] = "passive"
                                    _add_template_candidate(index, template_name, record, 1)
                                end
                            end
                        end
                        if type(passive.identifier) == "string" then
                            record.declared_templates[passive.identifier] = "identifier"
                            _add_template_candidate(index, passive.identifier, record, 2)
                        elseif type(passive.identifier) == "table" then
                            for _, identifier in pairs(passive.identifier) do
                                if type(identifier) == "string" then
                                    record.declared_templates[identifier] = "identifier"
                                    _add_template_candidate(index, identifier, record, 2)
                                end
                            end
                        end
                    end
                    local coherency = def.coherency
                    if type(coherency) == "table" then
                        if type(coherency.buff_template_name) == "string" then
                            record.declared_templates[coherency.buff_template_name] = "coherency"
                            _add_template_candidate(index, coherency.buff_template_name, record, 1)
                        end
                        if type(coherency.buff_template_names) == "table" then
                            for _, template_name in pairs(coherency.buff_template_names) do
                                if type(template_name) == "string" then
                                    record.declared_templates[template_name] = "coherency"
                                    _add_template_candidate(index, template_name, record, 1)
                                end
                            end
                        end
                    end

                    local recursive = {}
                    _collect_recursive_buff_refs(def, recursive, {}, 8)
                    for template_name in pairs(recursive) do
                        if not record.declared_templates[template_name] then
                            record.declared_templates[template_name] = "recursive"
                            _add_template_candidate(index, template_name, record, 3)
                        end
                    end
                end
            end
        end
        _build_layout_records(index, archetype, _layout_for(archetype))
    end
    for _, bucket in pairs(index.by_template) do
        table.sort(bucket, function(a, b)
            if a.evidence ~= b.evidence then return a.evidence < b.evidence end
            if a.archetype ~= b.archetype then return a.archetype < b.archetype end
            return a.talent_id < b.talent_id
        end)
    end
    mod._talent_index = index
    return index
end

function M.lookup_template(template_name, archetype_hint)
    if type(template_name) ~= "string" or template_name == "" then return nil end
    local bucket = M.build().by_template[template_name]
    if not bucket then return nil end
    if archetype_hint then
        for i = 1, #bucket do if bucket[i].archetype == archetype_hint then return bucket[i].record end end
    end
    return bucket[1].record
end

function M.lookup_talent(talent_id)
    if type(talent_id) ~= "string" then return nil end
    return M.build().by_talent[talent_id]
end

function mod.talent_index.lookup_tree_loc(archetype, loc)
    if type(archetype) ~= "string" or archetype == "" or type(loc) ~= "string" or loc == "" then
        return nil
    end

    local by_loc = M.build().tree_records_by_loc[archetype]
    local record = by_loc and by_loc[loc]

    return type(record) == "table" and record or nil
end

return M

