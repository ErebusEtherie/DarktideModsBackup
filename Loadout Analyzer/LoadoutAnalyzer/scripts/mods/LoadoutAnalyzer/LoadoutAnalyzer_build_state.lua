local mod = get_mod("LoadoutAnalyzer")

-- ---------------------------------------------------------------------------
-- Build State: lets the player choose the stacks and starting state of the
-- conditional effects in their current build, e.g. Reciprocity 0-5.
--
-- What the build has comes from its live buffs, so talents, blessings and perks all
-- work the same way. LoadoutAnalyzer_rules.lua says what each buff grants or reads,
-- because that isn't available at runtime.
--
-- Stacks are granted when a drill starts, then play out normally.
-- ---------------------------------------------------------------------------

local rules = mod:io_dofile("LoadoutAnalyzer/scripts/mods/LoadoutAnalyzer/LoadoutAnalyzer_rules")

local HEALTH_KEY, TOUGHNESS_KEY, PERIL_KEY = "__health", "__toughness", "__peril"
local TOUGHNESS_STEP = 25
-- Not 100: the gauge explodes at full, and a drill shouldn't start with the player about to.
local PERIL_STEP, PERIL_MAX = 10, 90

-- These pick between templates in a start_func, which rules can't see: a talent's special
-- rule swaps in a version with a higher cap or a longer duration. The first rule the build
-- has wins, as in the game, and the base template is used otherwise.
local VARIANTS = {
    veteran_snipers_focus_stat_buff = { { rule = "veteran_snipers_focus_increased_stacks", template = "veteran_snipers_focus_stat_buff_increased_stacks" } },
    psyker_souls = { { rule = "psyker_increased_max_souls", template = "psyker_souls_increased_max_stacks" } },
    psyker_marked_enemies_passive_bonus_stacking = {
        { rule = "psyker_mark_increased_max_stacks", template = "psyker_marked_enemies_passive_bonus_stacking_increased_stacks" },
        { rule = "psyker_mark_increased_duration", template = "psyker_marked_enemies_passive_bonus_stacking_increased_duration" },
    },
}
local IS_VARIANT = {}
for _, variants in pairs(VARIANTS) do
    for _, variant in ipairs(variants) do IS_VARIANT[variant.template] = true end
end

-- Two rows of one talent that would read the same: what tells them apart.
local LABEL_SUFFIX = {
    psyker_cycle_stacking_warp_damage = "state_warp_damage",
    psyker_cycle_stacking_non_warp_damage = "state_non_warp_damage",
    cryptic_hybrid_melee_damage_buff = "state_melee_damage",
    cryptic_hybrid_ranged_damage_buff = "state_ranged_damage",
}

local function humanize(name)
    local text = name:gsub("^weapon_trait_bespoke_", ""):gsub("^weapon_trait_", ""):gsub("_child$", ""):gsub("_buff$", ""):gsub("_", " ")
    return text:sub(1, 1):upper() .. text:sub(2)
end

-- Buff template -> display name of the talent that applies it.
local function talent_names(player)
    local names = {}
    local profile = player:profile()
    local archetype = profile and profile.archetype
    for talent_name in pairs(profile and profile.talents or {}) do
        local def = archetype and archetype.talents and archetype.talents[talent_name]
        local passive = def and def.passive
        local templates = passive and passive.buff_template_name
        if type(templates) == "string" then templates = { templates } end
        for _, template in ipairs(templates or {}) do
            local ok, text = pcall(Localize, def.display_name)
            names[template] = ok and text or humanize(talent_name)
        end
    end
    -- Blessings on the equipped weapons: the buff templates of each trait take the trait's own name.
    pcall(function()
        local MasterItems = mod:original_require("scripts/backend/master_items")
        local WeaponTraitTemplates = mod:original_require("scripts/settings/equipment/weapon_traits/weapon_trait_templates")
        local definitions = MasterItems.get_cached()
        local loadout = profile and profile.loadout or {}
        for _, slot in ipairs({ "slot_primary", "slot_secondary" }) do
            local item = loadout[slot]
            local traits = item and item.traits or {}
            for i = 1, #traits do
                local definition = traits[i].id and definitions[traits[i].id]
                local trait = definition and definition.trait and WeaponTraitTemplates[definition.trait]
                if definition and definition.display_name and trait then
                    local ok, text = pcall(Localize, definition.display_name)
                    if ok and type(text) == "string" and text ~= "" then
                        for buff_name in pairs(trait.buffs or {}) do names[buff_name] = text end
                    end
                end
            end
        end
    end)
    return names
end

local function selected_values()
    return mod:get("build_state") or {}
end

function mod.build_state_set(key, value)
    local values = selected_values()
    values[key] = value
    mod:set("build_state", values)
end

-- Rows for the window: { key, label, min, max, step, value, suffix }, plus how to apply them.
function mod.build_state_rows()
    local player = Managers.player:local_player(1)
    local player_unit = player and player.player_unit
    if not player_unit or not ALIVE[player_unit] then return nil end

    local BuffTemplates = mod:original_require("scripts/settings/buff/buff_templates")
    local buff_extension = ScriptUnit.extension(player_unit, "buff_system")
    local talent_extension = ScriptUnit.has_extension(player_unit, "talent_system")
    local names = talent_names(player)
    local values = selected_values()
    local rows, seen, uses_health, uses_toughness = {}, {}, false, false
    local profile = player:profile()
    local has_peril = profile and profile.archetype and profile.archetype.name == "psyker"

    for _, instance in pairs(buff_extension._buffs_by_index) do
        local parent = instance:template_name()
        uses_health = uses_health or rules.health[parent] == true
        uses_toughness = uses_toughness or rules.toughness[parent] == true
        for child, parent_managed in pairs(rules.stacks[parent] or {}) do
            local template_name = child
            for _, variant in ipairs(VARIANTS[child] or {}) do
                if talent_extension and talent_extension:has_special_rule(variant.rule) then
                    template_name = variant.template
                    break
                end
            end
            local template = BuffTemplates[template_name]
            -- An aura isn't a stack: it's on whenever the player has it, and allies' copies
            -- are the Coherency screen's.
            if template and not seen[template_name] and not IS_VARIANT[child] and not template.coherency_id then
                seen[template_name] = true
                local override = instance._template_override_data
                local max = parent_managed and override and override.max_stacks or template.max_stacks or 1
                -- Parent buffs always hold one stack, and the game has no way to go below it.
                local min = parent_managed and 1 or 0
                local label = names[parent] or humanize(template_name)
                if LABEL_SUFFIX[template_name] then label = label .. ": " .. mod:localize(LABEL_SUFFIX[template_name]) end
                rows[#rows + 1] = {
                    key = template_name,
                    label = label,
                    min = min,
                    max = max,
                    step = 1,
                    value = math.clamp(values[template_name] or min, min, max),
                    parent_instance = parent_managed and instance or nil,
                }
            end
        end
    end
    table.sort(rows, function(a, b) return a.label < b.label end)

    if has_peril then
        table.insert(rows, 1, {
            key = PERIL_KEY, label = mod:localize("state_starting_peril"), min = 0, max = PERIL_MAX, step = PERIL_STEP,
            value = math.clamp(values[PERIL_KEY] or 0, 0, PERIL_MAX), suffix = "%",
        })
    end
    if uses_toughness then
        table.insert(rows, 1, {
            key = TOUGHNESS_KEY, label = mod:localize("state_starting_toughness"), min = 0, max = 100, step = TOUGHNESS_STEP,
            value = values[TOUGHNESS_KEY] or 100, suffix = "%",
        })
    end
    if uses_health then
        local max_wounds = ScriptUnit.extension(player_unit, "health_system"):max_wounds()
        table.insert(rows, 1, {
            key = HEALTH_KEY, label = mod:localize("state_missing_segments"), min = 0, max = max_wounds - 1, step = 1,
            value = math.clamp(values[HEALTH_KEY] or 0, 0, max_wounds - 1),
        })
    end
    return rows
end

-- Peril starts a drill where the player set it. It's put back to empty afterwards.
function mod.build_state_clear_peril(player_unit)
    ScriptUnit.extension(player_unit, "unit_data_system"):write_component("warp_charge").current_percentage = 0
end

local function set_stacks(row, buff_extension, t)
    if row.parent_instance then
        local missing = row.value - row.parent_instance._num_child_stacks
        if missing > 0 then row.parent_instance:_add_child_buff_stack(t, missing) end
    else
        local missing = row.value - buff_extension:current_stacks(row.key)
        if missing > 0 then buff_extension:add_internally_controlled_buff_with_stacks(row.key, missing, t) end
    end
end

-- Returns what was applied as text for the report, and whether the player's health or
-- toughness changed and needs restoring afterwards.
function mod.build_state_apply(t)
    local player_unit = Managers.player:local_player(1).player_unit
    local buff_extension = ScriptUnit.extension(player_unit, "buff_system")
    local applied, changed_player = {}, false
    for _, row in ipairs(mod.build_state_rows() or {}) do
        if row.key == HEALTH_KEY then
            if row.value > 0 then
                local health = ScriptUnit.extension(player_unit, "health_system")
                -- Half a point past the boundary: segments are counted with a floor.
                local damage = row.value * health:max_health() / health:max_wounds() + 0.5
                health:add_damage(math.max(0, damage - health:damage_taken()), 0)
                changed_player = true
                applied[#applied + 1] = string.format("%s %d", row.label, row.value)
            end
        elseif row.key == TOUGHNESS_KEY then
            if row.value < 100 then
                local toughness = ScriptUnit.extension(player_unit, "toughness_system")
                local wanted_damage = toughness:max_toughness() * (100 - row.value) / 100
                toughness:add_damage(math.max(0, wanted_damage - toughness:toughness_damage()), nil, nil, nil, "melee")
                changed_player = true
                applied[#applied + 1] = string.format("%s %d%%", row.label, row.value)
            end
        elseif row.key == PERIL_KEY then
            if row.value > 0 then
                local unit_data = ScriptUnit.extension(player_unit, "unit_data_system")
                unit_data:write_component("warp_charge").current_percentage = row.value / 100
                changed_player = true
                applied[#applied + 1] = string.format("%s %d%%", row.label, row.value)
            end
        elseif row.value > row.min then
            set_stacks(row, buff_extension, t)
            applied[#applied + 1] = string.format("%s %d/%d", row.label, row.value, row.max)
        end
    end
    return table.concat(applied, ", "), changed_player
end
