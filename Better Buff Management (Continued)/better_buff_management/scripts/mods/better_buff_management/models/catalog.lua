local mod = get_mod('better_buff_management')
mod:io_dofile('better_buff_management/scripts/mods/better_buff_management/utilities/string')
mod:io_dofile('better_buff_management/scripts/mods/better_buff_management/utilities/table')

-- Buff catalog + saved assignments: the non-UI data layer the editor view works on. Moved from
-- v1's ui/window.lua (catalog build/load/save) and ui/components/search_component.lua (recent-name
-- aliasing) so the view never touches BUFF_TEMPLATES or master items itself.

-- Source Code requires
local BUFF_TEMPLATES = require('scripts/settings/buff/buff_templates')
local MASTER_ITEMS = require('scripts/backend/master_items')
local WEAPON_TRAIT_TEMPLATES = require('scripts/settings/equipment/weapon_traits/weapon_trait_templates')

local BuffData = mod:io_dofile('better_buff_management/scripts/mods/better_buff_management/models/buff_data')

local BUFFS_DATA_SETTING_ID = 'buffs_data'
local BUFFS_CATALOG_SETTING_ID = 'buffs_catalog'

local Catalog = {}

-- Weapon-trait buffs whose spawning TRAIT is named differently from the buff.
-- A trait's icon lives on its trait master item, keyed by the TRAIT name, but many
-- bespoke traits spawn a buff whose template name differs from the trait key --
-- e.g. trait 'weapon_trait_bespoke_shotpistol_shield_p1_windup_increases_power'
-- ("Pinpointing Target") spawns buff '..._increases_power_while_aiming'. get_icon
-- scans master items by trait name, so a buff whose name doesn't equal its trait
-- key finds no icon and gets dropped from the catalog entirely. Map each buff name
-- to the trait(s) that reference it (WeaponTraitTemplates[trait].buffs is keyed by
-- buff_template_name, exactly as buff.lua resolves overrides) so the scan can match
-- on the trait name too. Skip the buff_name == trait_name case -- already covered.
local BUFF_TO_TRAIT_NAMES = {}
for trait_name, trait_template in pairs(WEAPON_TRAIT_TEMPLATES) do
    if type(trait_template) == 'table' and type(trait_template.buffs) == 'table' then
        for buff_name in pairs(trait_template.buffs) do
            if type(buff_name) == 'string' and buff_name ~= '' and buff_name ~= trait_name then
                local list = BUFF_TO_TRAIT_NAMES[buff_name]
                if not list then
                    list = {}
                    BUFF_TO_TRAIT_NAMES[buff_name] = list
                end
                list[#list + 1] = trait_name
            end
        end
    end
end

local PARENT_BY_CHILD = {}

local function _map_child(child_name, template_name)
    if type(child_name) == 'string' and child_name ~= '' and PARENT_BY_CHILD[child_name] == nil then
        PARENT_BY_CHILD[child_name] = template_name
    end
end

for template_name, template in pairs(BUFF_TEMPLATES) do
    if type(template_name) == 'string' and type(template) == 'table' then
        _map_child(template.child_buff_template, template_name)

        -- Weapon-trait proc buffs spawn their icon-bearing child through
        -- buff_data.internal_buff_name instead of child_buff_template (see
        -- base_weapon_trait_buff_templates guaranteed_melee_crit_on_activated_kill).
        -- Only the parent is assignable (the child has no icon of its own and never
        -- reaches the catalog), so the recorded child name must alias back to it.
        local buff_data = template.buff_data
        if type(buff_data) == 'table' then
            _map_child(buff_data.internal_buff_name, template_name)
        end
    end
end

-- -------------------------------
-- ---- Icon name candidates -----
-- -------------------------------

local function _add_unique_name(candidate_names, value)
    if not value or value == '' then
        return
    end

    for _, existing_value in ipairs(candidate_names) do
        if existing_value == value then
            return
        end
    end

    table.insert(candidate_names, value)
end

local function _get_buff_name_candidates(buff_name)
    local candidate_names = {}

    _add_unique_name(candidate_names, buff_name)
    _add_unique_name(candidate_names, buff_name:gsub('_parent$', ''))
    _add_unique_name(candidate_names, buff_name:gsub('_child$', ''))
    _add_unique_name(candidate_names, buff_name:gsub('_proc$', ''))

    return candidate_names
end

-- Extend a buff's candidate-name list (in place) with the trait names that spawn
-- any of those buff names, so the item scan can match a trait item whose .trait is
-- the trait key rather than the buff name. Deduped via _add_unique_name.
local function _append_trait_candidates(candidate_names)
    local original_count = #candidate_names

    for i = 1, original_count do
        local trait_names = BUFF_TO_TRAIT_NAMES[candidate_names[i]]
        if trait_names then
            for j = 1, #trait_names do
                _add_unique_name(candidate_names, trait_names[j])
            end
        end
    end

    return candidate_names
end

local function _item_has_trait_name(item, candidate_names)
    if type(item) ~= 'table' then
        return false
    end

    for _, candidate_name in ipairs(candidate_names) do
        if item.trait == candidate_name or item.trait_name == candidate_name then
            return true
        end

        if type(item.traits) == 'table' then
            for _, trait in pairs(item.traits) do
                if trait == candidate_name then
                    return true
                end

                if type(trait) == 'table' then
                    if trait.name == candidate_name or trait.id == candidate_name or trait.trait == candidate_name or
                        trait.trait_name == candidate_name then
                        return true
                    end
                end
            end
        end
    end

    return false
end

local function get_icon(buff_template, cached_items)
    if buff_template.hide_icon_in_hud then
        return nil
    end

    if buff_template.hud_icon then
        return buff_template.hud_icon
    end

    local candidate_names = _get_buff_name_candidates(buff_template.name)

    for _, candidate_name in ipairs(candidate_names) do
        local parent = table.find_by_key(BUFF_TEMPLATES, 'child_buff_template', candidate_name)
        if parent and BUFF_TEMPLATES[parent] and BUFF_TEMPLATES[parent].hud_icon then
            return BUFF_TEMPLATES[parent].hud_icon
        end
    end

    if buff_template.child_buff_template then
        local child_template = table.find_by_key(BUFF_TEMPLATES, 'name', buff_template.child_buff_template)
        if child_template and child_template.hud_icon then
            return child_template.hud_icon
        end
    end

    if type(cached_items) ~= 'table' then
        cached_items = {}
    end

    -- Add trait names that spawn this buff (only needed for the item scan; the
    -- BUFF_TEMPLATES parent/child lookups above key on buff names, not trait keys).
    _append_trait_candidates(candidate_names)

    for _, item in pairs(cached_items) do
        if _item_has_trait_name(item, candidate_names) then
            if item.icon and item.icon ~= '' then
                return item.icon
            end

            if item.hud_icon and item.hud_icon ~= '' then
                return item.hud_icon
            end
        end
    end

    return nil
end

-- -------------------------------
-- ------ Catalog + storage ------
-- -------------------------------

local function _clone_buffs_data(source_buffs_data)
    local cloned_buffs_data = {}

    if table.is_nil_or_empty(source_buffs_data) then
        return cloned_buffs_data
    end

    for name, buff_data in pairs(source_buffs_data) do
        if type(buff_data) == 'table' and not string.is_nil_or_whitespace(buff_data.name or name) then
            cloned_buffs_data[name] = BuffData:new({
                name = buff_data.name or name,
                icon = buff_data.icon,
                is_hidden = buff_data.is_hidden,
                bar_name = buff_data.bar_name
            })
        end
    end

    return cloned_buffs_data
end

local function _create_catalog_entry(buff_data)
    if type(buff_data) ~= 'table' then
        return nil
    end

    if string.is_nil_or_whitespace(buff_data.name) then
        return nil
    end

    if string.is_nil_or_whitespace(buff_data.icon) then
        return nil
    end

    return {
        name = buff_data.name,
        icon = buff_data.icon
    }
end

local function _read_catalog(raw_catalog)
    local catalog = {}

    if table.is_nil_or_empty(raw_catalog) then
        return catalog
    end

    for key, data in pairs(raw_catalog) do
        if type(data) == 'table' then
            local name = data.name or key
            local template = BUFF_TEMPLATES[name]

            if template and not string.is_nil_or_whitespace(data.icon) then
                catalog[name] = BuffData:new({
                    name = name,
                    icon = data.icon
                })
            end
        end
    end

    return catalog
end

local function _overlay_saved_assignments(buffs_data, raw_buffs_data)
    if table.is_nil_or_empty(raw_buffs_data) then
        return
    end

    for key, data in pairs(raw_buffs_data) do
        if type(data) == 'table' and not string.is_nil_or_whitespace(data.name) then
            local template = BUFF_TEMPLATES[data.name]

            if template then
                if buffs_data[data.name] == nil then
                    buffs_data[data.name] = BuffData:new({
                        name = data.name,
                        icon = data.icon
                    })
                end

                buffs_data[data.name].is_hidden = data.is_hidden or false
                buffs_data[data.name].bar_name = data.bar_name
            end
        end
    end
end

-- Module cache (v1 kept these on the imgui window instance).
local _catalog_cache = nil
local _buffs_data = nil
local _revision = 0
local _sorted = nil
local _sorted_revision = -1

local function _reindex_catalog_data()
    local catalog = {}
    local cached_items = MASTER_ITEMS.get_cached()

    for buff_category, template in pairs(BUFF_TEMPLATES) do
        if not (buff_category == 'PREDICTED' or buff_category == 'NON_PREDICTED') then
            local icon = get_icon(template, cached_items)

            if not string.is_nil_or_whitespace(icon) then
                catalog[template.name] = BuffData:new({
                    name = template.name,
                    icon = icon
                })
            end
        end
    end

    _catalog_cache = catalog

    local save_catalog = {}
    for name, buff_data in pairs(catalog) do
        local catalog_entry = _create_catalog_entry(buff_data)
        if catalog_entry then
            save_catalog[name] = catalog_entry
        end
    end

    mod:set(BUFFS_CATALOG_SETTING_ID, save_catalog)

    return catalog
end

local function _load_catalog_data()
    if _catalog_cache ~= nil then
        return _catalog_cache
    end

    local catalog = _read_catalog(mod:get(BUFFS_CATALOG_SETTING_ID))

    if table.is_nil_or_empty(catalog) then
        catalog = _reindex_catalog_data()
    else
        _catalog_cache = catalog
    end

    return _catalog_cache or {}
end

-- Map name -> BuffData (catalog entries + saved bar assignments), cached until invalidated.
-- The editor mutates bar_name on these entries in place and saves on exit.
Catalog.load_buffs_data = function()
    if _buffs_data ~= nil then
        return _buffs_data
    end

    local buffs_data = _clone_buffs_data(_load_catalog_data())
    _overlay_saved_assignments(buffs_data, mod:get(BUFFS_DATA_SETTING_ID))

    _buffs_data = buffs_data
    _revision = _revision + 1
    return _buffs_data
end

-- Only assigned entries are persisted (v1 _save_buffs_data semantics).
Catalog.save_buffs_data = function(buffs_data)
    local save_data = {}

    if not table.is_nil_or_empty(buffs_data) then
        for _, data in pairs(buffs_data) do
            if not string.is_nil_or_whitespace(data.bar_name) then
                save_data[data.name] = data:save_data()
            end
        end
    end

    mod:set(BUFFS_DATA_SETTING_ID, save_data)
end

Catalog.invalidate = function()
    _catalog_cache = nil
    _buffs_data = nil
    _revision = _revision + 1
end

-- Rebuild the catalog from BUFF_TEMPLATES + master items, then re-overlay saved assignments.
Catalog.reindex = function()
    Catalog.invalidate()

    local buffs_data = _clone_buffs_data(_reindex_catalog_data())
    _overlay_saved_assignments(buffs_data, mod:get(BUFFS_DATA_SETTING_ID))

    _buffs_data = buffs_data
    _revision = _revision + 1
    return _buffs_data
end

Catalog.clear = function()
    mod:set(BUFFS_CATALOG_SETTING_ID, {})
    Catalog.invalidate()
end

-- Array of every entry sorted by name; cached per load/reindex (names never change in place).
Catalog.sorted = function(buffs_data)
    if _sorted and _sorted_revision == _revision and buffs_data == _buffs_data then
        return _sorted
    end

    local sorted = {}
    for _, data in pairs(buffs_data or {}) do
        if type(data) == 'table' and type(data.name) == 'string' then
            sorted[#sorted + 1] = data
        end
    end
    table.sort(sorted, function(a, b)
        return a.name < b.name
    end)

    _sorted = sorted
    _sorted_revision = _revision
    return sorted
end

-- -------------------------------
-- ------ Recent-name aliases ----
-- -------------------------------

local function _normalize_buff_name(buff_name)
    if type(buff_name) ~= 'string' then
        return nil
    end

    local normalized_name = buff_name:gsub('_parent$', ''):gsub('_child$', ''):gsub('_proc$', '')
    if normalized_name == '' then
        return nil
    end

    return normalized_name
end

local function _set_alias(alias_index, alias_name, entry)
    if type(alias_name) ~= 'string' or alias_name == '' then
        return
    end

    if alias_index[alias_name] == nil then
        alias_index[alias_name] = entry
    end
end

-- Recorded recent names are whatever instance actually rendered (often a child / proc buff),
-- so index every catalog entry under all names that can stand for it. Values are BuffData.
Catalog.alias_index = function(buffs_data)
    local alias_index = {}

    for key, buff in pairs(buffs_data or {}) do
        if type(buff) == 'table' and buff.icon and buff.icon ~= '' then
            local buff_name = buff.name or key
            local normalized_name = _normalize_buff_name(buff_name)
            local template = BUFF_TEMPLATES[buff_name] or BUFF_TEMPLATES[normalized_name]

            _set_alias(alias_index, key, buff)
            _set_alias(alias_index, buff_name, buff)
            _set_alias(alias_index, normalized_name, buff)

            if normalized_name then
                _set_alias(alias_index, normalized_name .. '_parent', buff)
                _set_alias(alias_index, normalized_name .. '_child', buff)
                _set_alias(alias_index, normalized_name .. '_proc', buff)
            end

            if type(template) == 'table' then
                _set_alias(alias_index, template.name, buff)
                _set_alias(alias_index, template.child_buff_template, buff)

                -- The child this parent spawns internally is what actually renders,
                -- so that is the name the observer records into the recent list.
                local template_buff_data = template.buff_data
                if type(template_buff_data) == 'table' then
                    _set_alias(alias_index, template_buff_data.internal_buff_name, buff)
                end
            end

            _set_alias(alias_index, PARENT_BY_CHILD[buff_name], buff)
            _set_alias(alias_index, PARENT_BY_CHILD[normalized_name], buff)
        end
    end

    return alias_index
end

Catalog.resolve_recent = function(alias_index, buff_name)
    if type(buff_name) ~= 'string' or buff_name == '' then
        return nil
    end

    local normalized_name = _normalize_buff_name(buff_name)
    return alias_index[buff_name] or alias_index[normalized_name] or alias_index[(normalized_name or '') .. '_parent'] or
        alias_index[(normalized_name or '') .. '_child'] or alias_index[(normalized_name or '') .. '_proc'] or nil
end

-- Shared with models/buff_info.lua (tooltip name resolution walks the same buff/trait relations).
Catalog.BUFF_TO_TRAIT_NAMES = BUFF_TO_TRAIT_NAMES
Catalog.PARENT_BY_CHILD = PARENT_BY_CHILD
Catalog.normalize_buff_name = _normalize_buff_name

mod.catalog = Catalog

return Catalog
