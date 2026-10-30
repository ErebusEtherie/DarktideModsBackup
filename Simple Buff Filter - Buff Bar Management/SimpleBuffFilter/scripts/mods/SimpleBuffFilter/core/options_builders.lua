local mod = get_mod("SimpleBuffFilter")
if not mod then return end

--[[
options_builders.lua – helper builders for DMF dropdowns: pre-tints rule labels and supplies rule lists.
]]

-- Ensure prefs helpers are available even when DMF loads the data file first
if not mod.prefs then
    mod:io_dofile("SimpleBuffFilter/scripts/mods/SimpleBuffFilter/core/prefs")
end

local Colors = mod:io_dofile("SimpleBuffFilter/scripts/mods/SimpleBuffFilter/util/colors")
local BuffTemplates = require("scripts/settings/buff/buff_templates")

local SBF_BUFF_ICON_MATERIAL = "content/ui/materials/icons/buffs/hud/buff_container_with_background"

-- Resolve the vanilla HUD artwork for one stored buff id. Some talent buffs are
-- implementation parents whose visible HUD artwork lives on an immediate child,
-- so mirror the same small family traversal SBF already uses for catalogue admission.
local function _buff_hud_art(template_name)
    if type(template_name) ~= "string" or template_name == "" then
        return nil, nil
    end

    local template = BuffTemplates[template_name]
    if type(template) ~= "table" then
        return nil, nil
    end

    local function art_from(candidate)
        if type(candidate) ~= "table" or candidate.hide_icon_in_hud == true then
            return nil, nil
        end

        local icon = candidate.hud_icon
        local gradient_map = candidate.hud_icon_gradient_map

        if type(icon) == "string" and icon ~= ""
            and type(gradient_map) == "string" and gradient_map ~= "" then
            return icon, gradient_map
        end

        return nil, nil
    end

    local icon, gradient_map = art_from(template)
    if icon then
        return icon, gradient_map
    end

    local child_name = template.child_buff_template
    icon, gradient_map = art_from(type(child_name) == "string" and BuffTemplates[child_name] or nil)
    if icon then
        return icon, gradient_map
    end

    local buff_data = template.buff_data
    local internal_name = type(buff_data) == "table" and buff_data.internal_buff_name or nil

    return art_from(type(internal_name) == "string" and BuffTemplates[internal_name] or nil)
end

-- ---------- rule labels (mix of mod & game loc) -----------------------------
local RULE_LABEL_KEYS = {
    allow              = "loc_settings_menu_group_display",
    hide               = "loc_social_menu_player_blocked",
    only_in_psykhanium = "loc_training_grounds_view_intro_title",
}

local function _resolve_label_key(key)
    if not key then return "" end
    if type(key) == "string" and key:find("^loc_") then
        local s = Localize(key)
        if type(s) == "string" and s ~= ("<" .. key .. ">") then
            return s
        end
        return key
    else
        local s = mod:localize(key)
        if type(s) == "string" then return s end
        return key
    end
end

-- ---------- shared, pre-tinted rule option arrays ---------------------------

local function _build_rule_options()
    local order = { "allow", "hide", "only_in_psykhanium" }
    local out = {}
    for i = 1, #order do
        local v       = order[i]
        local label   = _resolve_label_key(RULE_LABEL_KEYS[v])
        out[#out + 1] = { text = Colors.tint_rule(label, v), value = v, localize = false }
    end
    return out
end

mod.rules_shared_options        = _build_rule_options()
mod.weapon_rules_shared_options = _build_rule_options()

-- ---------- Generic builder for any group -----------------------------------

local function _get_options_for_group(target_group, talent_archetype)
    local opts = {
        {
            title    = Localize("loc_group_finder_slot_tag_button_default_value"), -- "None"
            text     = Localize("loc_group_finder_slot_tag_button_default_value"),
            value    = "",
            localize = false,
        },
        {
            title    = Localize("loc_enginseer_a__event_scan_more_data_01"), -- "Refresh..."
            text     = Localize("loc_enginseer_a__event_scan_more_data_01"),
            value    = "__collect__",
            localize = false
        },
    }

    local p = mod.prefs and mod.prefs.buffs or {}
    local unique = {} -- [loc_key] = { rule, bar, icon, gradient_map, icon_id }

    -- First pass: collect unique semantic entries for this group. Several raw
    -- buff ids can collapse to one talent entry; retain one deterministic HUD
    -- artwork pair from the available mappings.
    for id, entry in pairs(p) do
        if entry.group == target_group and entry.loc then
            local data = unique[entry.loc]

            if not data then
                data = {
                    rule = entry.rule,
                    bar = math.clamp(math.floor(tonumber(entry.bar) or 1), 1, mod.MAX_BUFF_BARS),
                }
                unique[entry.loc] = data
            end

            if talent_archetype and type(id) == "string" then
                local icon, gradient_map = _buff_hud_art(id)

                -- pairs() order is undefined, so use the lexicographically
                -- smallest valid buff id to make the representative stable.
                if icon and (not data.icon_id or id < data.icon_id) then
                    data.icon = icon
                    data.gradient_map = gradient_map
                    data.icon_id = id
                end
            end
        end
    end

    -- Resolve the final visible label before sorting. Keep each entry's data
    -- (including talent artwork) attached to the same record so reordering the
    -- dropdown cannot desynchronise labels and icons.
    local entries = {}

    for loc, data in pairs(unique) do
        local label = loc

        if loc:find("^loc_") then
            local s = Localize(loc)
            if type(s) == "string" and s ~= ("<" .. loc .. ">") then
                label = s
            end
        end

        entries[#entries + 1] = {
            loc = loc,
            data = data,
            label = label,
            sort_key = Utf8.lower(label),
        }
    end

    -- Sort by the resolved display string, not the loc_* key. The raw loc key
    -- is only a deterministic tie-breaker for distinct entries that localise
    -- to the same visible string.
    table.sort(entries, function(a, b)
        if a.sort_key == b.sort_key then
            local a_loc = string.lower(a.loc)
            local b_loc = string.lower(b.loc)

            if a_loc == b_loc then
                return a.loc < b.loc
            end

            return a_loc < b_loc
        end

        return a.sort_key < b.sort_key
    end)

    -- Build list. "None" and "Refresh..." remain pinned above these dynamic
    -- catalogue entries.
    for i = 1, #entries do
        local entry = entries[i]
        local loc = entry.loc
        local data = entry.data
        local rule = data.rule
        local bar = data.bar
        local label = ("%s (%d)"):format(entry.label, bar)

        local text = Colors.tint_rule(label, rule)
        local option = { text = text, value = loc, localize = false }

        -- Talent dropdowns only. hooks/options_talent_icons.lua replaces the
        -- live widget's icon passes after DMF has initialized them. option.icon
        -- remains a safe complete material only so DMF reserves icon space and
        -- maintains its native preview/row visibility and text offsets.
        if talent_archetype and data.icon and data.gradient_map then
            option.icon = "content/ui/materials/icons/presets/preset_01"
            option.sbf_hud_icon = data.icon
            option.sbf_hud_icon_gradient_map = data.gradient_map
        end

        opts[#opts + 1] = option
    end

    return opts
end

-- ---------- Specific group exports ------------------------------------------

function mod.get_talent_options_for(archetype)
    return _get_options_for_group(archetype, archetype)
end

function mod.get_weapon_trait_options(category)
    return _get_options_for_group(category)
end

function mod.get_misc_buff_options()
    return _get_options_for_group("misc")
end

function mod.get_mood_options()
    return _get_options_for_group("moods")
end

return true
