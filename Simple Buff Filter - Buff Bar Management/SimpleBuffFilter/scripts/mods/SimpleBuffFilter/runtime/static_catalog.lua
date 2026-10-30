-- File: scripts/mods/SimpleBuffFilter/runtime/static_catalog.lua
local mod = get_mod("SimpleBuffFilter"); if not mod then return end
--[[
static_catalog.lua – one-shot pre-catalogue for reliably attributable HUD buffs.

Purpose:
• Pre-populate talent/blessing dropdowns without requiring the user to trigger every buff first.
• Add only semantic mappings backed by strong static evidence.
• For talents, require membership in the archetype's current talent-builder tree.
• Require the semantic loc_* key to resolve to real localized text.
• Add only one representative raw buff id per (group + loc) scope.
• Never touch an already-captured raw buff id or an already-represented semantic scope.
• Mark generated entries as source="static" so the live HUD resolver can confirm/correct them.
• Runtime discovery remains authoritative.

Master-item data may not exist yet when mods finish loading. Talent candidates can be built
immediately; blessing candidates are deferred through one MasterItems cache listener if needed.
The listener stays registered only for lifecycle safety, but a guard makes later cache deliveries no-ops.
]]

local BuffTemplates = require("scripts/settings/buff/buff_templates")
local MasterItems = require("scripts/backend/master_items")
local Items = require("scripts/utilities/items")
local WeaponTraitTemplates = require("scripts/settings/equipment/weapon_traits/weapon_trait_templates")

local Resolve = mod.resolve or mod:io_dofile("SimpleBuffFilter/scripts/mods/SimpleBuffFilter/util/resolve")
local TalentIndex = mod.talent_index or mod:io_dofile("SimpleBuffFilter/scripts/mods/SimpleBuffFilter/util/talent_index")

mod._static_catalog_started = mod._static_catalog_started or false
mod._static_catalog_master_done = mod._static_catalog_master_done or false
mod._static_catalog_master_listener = mod._static_catalog_master_listener or nil

local _valid_loc_cache = {}

local function _valid_loc_key(loc)
    if type(loc) ~= "string" or loc == "" or loc == "-" or loc:find("^loc_") ~= 1 then
        return false
    end

    local cached = _valid_loc_cache[loc]
    if cached ~= nil then
        return cached
    end

    local localized = Localize(loc)
    local valid = type(localized) == "string" and
        localized ~= "" and
        localized ~= loc and
        localized ~= ("<" .. loc .. ">")

    _valid_loc_cache[loc] = valid
    return valid
end

local function _icon_bearing_template(template_name)
    if type(template_name) ~= "string" or template_name == "" then return false end

    local template = BuffTemplates[template_name]
    if type(template) ~= "table" then return false end

    return template.hide_icon_in_hud ~= true and type(template.hud_icon) == "string" and template.hud_icon ~= ""
end

-- Static candidates are admitted only when the template itself, its declared child, or its
-- internally spawned child has a real HUD icon. This keeps implementation-only templates out.
local function _has_hud_family(template_name)
    local template = BuffTemplates[template_name]
    if type(template) ~= "table" then return false end

    if _icon_bearing_template(template_name) then
        return true
    end

    if _icon_bearing_template(template.child_buff_template) then
        return true
    end

    local buff_data = template.buff_data
    if type(buff_data) == "table" and _icon_bearing_template(buff_data.internal_buff_name) then
        return true
    end

    return false
end

local function _scope_key(group, loc)
    return tostring(group) .. "\0" .. tostring(loc)
end

local function _existing_scopes()
    local scopes = {}

    for _, entry in pairs(mod.prefs and mod.prefs.buffs or {}) do
        if type(entry) == "table" and entry.group and entry.loc then
            scopes[_scope_key(entry.group, entry.loc)] = true
        end
    end

    return scopes
end

local function _offer_candidate(candidates, id, group, loc, external_hud_evidence)
    if type(id) ~= "string" or id == "" or type(group) ~= "string" or group == "" or not _valid_loc_key(loc) then
        return
    end

    if mod.prefs.buffs[id] ~= nil then
        return
    end

    -- Prefer an icon-bearing buff family. For blessings only, the trait master item's icon is also
    -- accepted as weaker HUD evidence because tier/runtime overrides can supply the actual buff icon.
    local hud_rank = _has_hud_family(id) and 2 or (external_hud_evidence and 1 or 0)
    if hud_rank == 0 then
        return
    end

    local current = candidates[id]
    if not current then
        candidates[id] = { group = group, loc = loc, conflict = false, hud_rank = hud_rank }
        return
    end

    if current.group ~= group or current.loc ~= loc then
        current.conflict = true
    elseif hud_rank > (current.hud_rank or 0) then
        current.hud_rank = hud_rank
    end
end

-- Persist at most one static representative for each semantic scope. Prefer the candidate with
-- direct buff-template HUD evidence; the representative raw id only exposes the semantic choice.
local function _commit_candidates(candidates)
    local ordered = {}
    for id, candidate in pairs(candidates) do
        ordered[#ordered + 1] = { id = id, candidate = candidate }
    end
    table.sort(ordered, function(a, b)
        local ar = (a.candidate and a.candidate.hud_rank) or 0
        local br = (b.candidate and b.candidate.hud_rank) or 0
        if ar ~= br then return ar > br end
        return a.id < b.id
    end)

    local scopes = _existing_scopes()
    local added = 0

    for i = 1, #ordered do
        local id = ordered[i].id
        local candidate = ordered[i].candidate

        if candidate and not candidate.conflict and mod.prefs.buffs[id] == nil then
            local scope = _scope_key(candidate.group, candidate.loc)
            if not scopes[scope] then
                mod.prefs_record_buff(id, candidate.group, candidate.loc, "allow", 1, "static", true)
                scopes[scope] = true
                added = added + 1
            end
        end
    end

    return added
end

local function _unique_talent_mapping(entries, archetype_hint)
    local group, loc = nil, nil

    for i = 1, #(entries or {}) do
        local entry = entries[i]
        local record = entry and entry.record

        -- Evidence 1 = passive/coherency buff declaration; 2 = passive identifier.
        -- Recursive format-value references are deliberately excluded from static cataloguing.
        if entry and entry.evidence and entry.evidence <= 2 and record and record.in_tree == true and
            (not archetype_hint or record.archetype == archetype_hint) and _valid_loc_key(record.display_name) then
            if not group then
                group = record.archetype
                loc = record.display_name
            elseif group ~= record.archetype or loc ~= record.display_name then
                return nil, nil
            end
        end
    end

    return group, loc
end

local function _related_talent_mapping(index, template)
    local related = template and (template.related_talents or template.realted_talents or template.related_talent)
    if type(related) == "string" then related = { related } end
    if type(related) ~= "table" then return nil, nil end

    local group, loc = nil, nil

    for i = 1, #related do
        local talent_id = related[i]
        local record = type(talent_id) == "string" and index.by_talent[talent_id] or nil

        if record and record.in_tree == true and _valid_loc_key(record.display_name) then
            if not group then
                group = record.archetype
                loc = record.display_name
            elseif group ~= record.archetype or loc ~= record.display_name then
                return nil, nil
            end
        end
    end

    return group, loc
end

local function _tree_contains_localized_talent(index, archetype, loc)
    if type(archetype) ~= "string" or type(loc) ~= "string" then return false end
    local locs = index.tree_loc_keys and index.tree_loc_keys[archetype]
    return type(locs) == "table" and locs[loc] == true
end

local function _talent_mapping_for_template(index, template_name, template)
    -- Preserve SBF's explicit corrections for known bad source links.
    local override_loc = Resolve and Resolve.static_misc_loc_key_for_template and
        Resolve.static_misc_loc_key_for_template(template_name)
    local override_arch = Resolve and Resolve.archetype_from_talent_id and
        Resolve.archetype_from_talent_id(template_name)

    if override_arch and _valid_loc_key(override_loc) and override_loc:find("^loc_talent_") == 1 and
        _tree_contains_localized_talent(index, override_arch, override_loc) then
        return override_arch, override_loc
    end

    local bucket = index.by_template[template_name]
    local hint = Resolve and Resolve.archetype_from_talent_id and Resolve.archetype_from_talent_id(template_name)
    local group, loc = _unique_talent_mapping(bucket, hint)

    if group and loc then
        return group, loc
    end

    return _related_talent_mapping(index, template)
end

local function _catalog_talents()
    if not (TalentIndex and TalentIndex.build) then return 0 end

    local index = TalentIndex.build()
    local candidates = {}

    for template_name, template in pairs(BuffTemplates) do
        if type(template_name) == "string" and type(template) == "table" and
            template.name == template_name and _has_hud_family(template_name) then
            local group, loc = _talent_mapping_for_template(index, template_name, template)
            if group and loc then
                _offer_candidate(candidates, template_name, group, loc)
            end
        end
    end

    return _commit_candidates(candidates)
end

local function _trait_category_groups(cached_items)
    local groups = {}

    for _, item in pairs(cached_items or {}) do
        if type(item) == "table" then
            local group = item.item_type == "WEAPON_MELEE" and "melee" or
                (item.item_type == "WEAPON_RANGED" and "ranged" or nil)

            if group then
                local category = Items.trait_category(item)
                if type(category) == "string" and category ~= "" then
                    local current = groups[category]
                    if current == nil then
                        groups[category] = group
                    elseif current ~= group then
                        groups[category] = false -- shared by melee+ranged: runtime context must decide
                    end
                end
            end
        end
    end

    return groups
end

local function _catalog_traits(cached_items)
    if type(cached_items) ~= "table" or next(cached_items) == nil then return 0 end

    local category_groups = _trait_category_groups(cached_items)
    local candidates = {}

    for _, item in pairs(cached_items) do
        if type(item) == "table" and item.item_type == "TRAIT" then
            local category = Items.trait_category(item)
            local group = category and category_groups[category]
            local trait_name = item.trait or item.trait_name
            local loc = item.display_name
            local trait_template = type(trait_name) == "string" and WeaponTraitTemplates[trait_name] or nil
            local trait_has_icon = (type(item.icon) == "string" and item.icon ~= "") or
                (type(item.hud_icon) == "string" and item.hud_icon ~= "")

            if (group == "melee" or group == "ranged") and _valid_loc_key(loc) and type(trait_template) == "table" then
                -- Most blessings declare their actual buff template(s) here.
                if type(trait_template.buffs) == "table" then
                    for buff_name in pairs(trait_template.buffs) do
                        if type(buff_name) == "string" and BuffTemplates[buff_name] then
                            _offer_candidate(candidates, buff_name, group, loc, trait_has_icon)
                        end
                    end
                end

                -- Some trait keys are themselves buff-template ids.
                if BuffTemplates[trait_name] then
                    _offer_candidate(candidates, trait_name, group, loc, trait_has_icon)
                end
            end
        end
    end

    return _commit_candidates(candidates)
end

local function _refresh_options_after_static_catalog(added)
    if not added or added <= 0 then return end

    if mod.flush_prefs_now then
        mod.flush_prefs_now()
    end

    local Rebuilder = mod:io_dofile("SimpleBuffFilter/scripts/mods/SimpleBuffFilter/util/options_rebuilder")
    if Rebuilder and Rebuilder.rebuild_silent_now then
        Rebuilder.rebuild_silent_now()
    end
end

local function _remove_master_listener()
    local listener = mod._static_catalog_master_listener
    if listener then
        MasterItems.remove_listener(listener)
        mod._static_catalog_master_listener = nil
    end
end

local function _catalog_traits_from_master_items(cached_items)
    if mod._static_catalog_master_done then return end
    mod._static_catalog_master_done = true
    _refresh_options_after_static_catalog(_catalog_traits(cached_items or MasterItems.get_cached()))
end

function mod.static_catalog_once()
    if mod._static_catalog_started then return end
    mod._static_catalog_started = true

    local talent_added = _catalog_talents()

    if MasterItems.has_data() then
        mod._static_catalog_master_done = true
        local trait_added = _catalog_traits(MasterItems.get_cached())
        _refresh_options_after_static_catalog(talent_added + trait_added)
        return
    end

    -- Talent data is static Lua and is already safe to expose. Blessing localisation/category
    -- requires master data, so finish that half exactly once when the cache first arrives.
    _refresh_options_after_static_catalog(talent_added)

    local function master_items_listener(_, cached_items)
        _catalog_traits_from_master_items(cached_items)
    end

    mod._static_catalog_master_listener = master_items_listener
    MasterItems.add_listener(master_items_listener)

    -- Close the tiny race where master data becomes available between has_data() and add_listener().
    if MasterItems.has_data() then
        _catalog_traits_from_master_items(MasterItems.get_cached())
    end
end

local previous_on_unload = mod.on_unload
function mod.on_unload(...)
    _remove_master_listener()
    mod._static_catalog_started = false
    mod._static_catalog_master_done = false
    if previous_on_unload then
        return previous_on_unload(...)
    end
end

return true
