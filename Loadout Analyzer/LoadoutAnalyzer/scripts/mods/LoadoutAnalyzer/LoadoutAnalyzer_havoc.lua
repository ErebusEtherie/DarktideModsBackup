local mod = get_mod("LoadoutAnalyzer")

-- ---------------------------------------------------------------------------
-- Havoc for drills: a rank and a chosen set of modifiers, picked in the window.
--
-- A real Havoc mission loads mutators when the mission loads, and those roll random
-- chances per enemy. Here each chosen effect is forced onto every drill enemy that can
-- have it, so runs compare cleanly, and only drill enemies are touched.
--
-- Rank: the game reads health, melee power and rank scaling through the game mode's
-- "havoc" extension, which the Psykhanium doesn't have. A hook in LoadoutAnalyzer.lua
-- returns the stand-in below for the length of a drill.
--
-- Stims: a stim is a behavior tree action (BtUseStimAction) that picks a random buff.
-- Hostile enemies are told they can use one, and a hook hands the action the chosen
-- buff, so they play the real animation. Passive enemies never see the player, and that
-- action needs line of sight, so they get the buff directly at the start. So do hostile
-- enemies that haven't used theirs by STIM_DEADLINE.
--
-- Player penalties: the rank's health, toughness, toughness regen and vent speed buffs,
-- added when the timer starts and removed when the drill ends. They come from the rank,
-- not Emperor's Fading Light.
--
-- Not reproduced: the armor model swaps from visual override mutators, and anything that
-- works through mission spawning.
-- ---------------------------------------------------------------------------

local STIM_DEADLINE = 8
local DEFAULT_RANK = 30
local MAX_RANK = 40

-- From the stim actions in breed_actions. Only the Crusher uses the ogryn set.
local STIM_COLORS = { "red", "yellow", "green", "blue" }
local OGRYN_STIM_BREEDS = { chaos_ogryn_executor = true }

local STIM_KEYS = { [0] = "off", "stim_random", "stim_red", "stim_yellow", "stim_green", "stim_blue" }
local FADING_LEVELS = { "I", "II" }

local function stim_name(value)
    return mod:localize(STIM_KEYS[value])
end

local function fading_level(value)
    return FADING_LEVELS[value] or mod:localize("off")
end

local function on_off(value)
    return mod:localize(value > 0 and "on" or "off")
end

-- Fading Light is otherwise spawn and pacing changes, and its stagger mutator
-- (havoc_higher_stagger_thresholds) is never read: stagger.lua asks for
-- mutator_higher_stagger_thresholds. That leaves II's +1 resistance.
local FADING_LOC = { "loc_havoc_increased_difficulty_name", "loc_havoc_highest_difficulty_name" }
local FADING_RESISTANCE = { 0, 1 }
local STIMS_LOC = "loc_havoc_stimmed_minions_name"

local active

local function value_of(key, default)
    local values = mod:get("havoc") or {}
    if values[key] == nil then return default end
    return values[key]
end

function mod.havoc_set(key, value)
    local values = mod:get("havoc") or {}
    values[key] = value
    mod:set("havoc", values)
end

local function modifier_name(modifier)
    return mod.game_text(modifier.loc, modifier.name)
end

local function fading_name(level)
    return mod.game_text(FADING_LOC[level], mod:localize("havoc_fading_fallback", FADING_LEVELS[level]))
end

local function stims_name()
    return mod.game_text(STIMS_LOC, mod:localize("havoc_stims_fallback"))
end

-- Rows for the window, in the same shape as Build State's.
function mod.havoc_rows()
    local rows = {
        { key = "rank", label = mod:localize("havoc_row_rank"), min = 1, max = MAX_RANK, step = 1,
            value = value_of("rank", DEFAULT_RANK), text = function(value) return tostring(value) end },
        { key = "fading_light", label = mod:localize("havoc_row_fading"), min = 0, max = 2, step = 1,
            value = value_of("fading_light", 0), text = fading_level },
        { key = "player_penalties", label = mod:localize("havoc_row_penalties"), min = 0, max = 1, step = 1,
            value = value_of("player_penalties", 1), text = on_off },
        { key = "stims", label = mod:localize("havoc_row_stims", stims_name()), min = 0, max = #STIM_KEYS, step = 1,
            value = value_of("stims", 0), text = stim_name },
    }
    mod.dlog("havoc menu, in-game stim name: %s", stims_name())
    for _, modifier in ipairs(mod.catalog.havoc_modifiers) do
        local max = modifier.max_stacks or 1
        rows[#rows + 1] = {
            key = modifier.id,
            label = modifier_name(modifier) .. ": " .. mod:localize("havoc_note_" .. modifier.id),
            min = 0, max = max, step = 1,
            value = value_of(modifier.id, 0),
            text = function(value) return modifier.max_stacks and string.format("%d / %d", value, max) or on_off(value) end,
        }
    end
    return rows
end

-- The challenge and resistance a real mission of this rank has, from Havoc.generate_havoc_data.
function mod.havoc_difficulty()
    local rank = value_of("rank", DEFAULT_RANK)
    local challenge, resistance
    if rank <= 10 then
        challenge, resistance = 3, 3
    elseif rank <= 20 then
        challenge, resistance = 4, 4
    elseif rank <= 30 then
        challenge, resistance = 5, 4
    else
        challenge, resistance = 5, 5
    end
    local fading = value_of("fading_light", 0)
    if fading > 0 then resistance = resistance + FADING_RESISTANCE[fading] end
    return { id = "havoc", name = mod.havoc_name({ rank = rank }), challenge = challenge, resistance = resistance, rank = rank }
end

function mod.havoc_name(values)
    return mod:localize("difficulty_havoc_rank", values.rank or DEFAULT_RANK)
end

-- Only known settings, within what the Havoc page allows.
function mod.havoc_clean(values)
    local limits = { rank = { 1, MAX_RANK }, fading_light = { 0, 2 }, player_penalties = { 0, 1 }, stims = { 0, #STIM_KEYS } }
    for _, modifier in ipairs(mod.catalog.havoc_modifiers) do
        limits[modifier.id] = { 0, modifier.max_stacks or 1 }
    end
    local clean = {}
    for key, limit in pairs(limits) do
        local value = tonumber(values[key])
        if value then clean[key] = math.max(limit[1], math.min(limit[2], math.floor(value))) end
    end
    return clean
end

-- ------------------------------------------------------------ rank modifiers

-- The config carries each rank's modifiers forward when it loads, so one entry is the
-- whole rank. Same split as GameModeExtensionHavoc._initialize_modifiers.
local function rank_modifiers(rank)
    local HavocSettings = mod:original_require("scripts/settings/havoc_settings")
    local HavocModifierConfig = mod:original_require("scripts/settings/havoc/havoc_modifier_config")
    local modifiers, player_buffs = {}, {}
    for name, level in pairs(HavocModifierConfig[math.min(rank, #HavocModifierConfig)]) do
        local template = HavocSettings.modifier_templates[name] and HavocSettings.modifier_templates[name][level]
        for key, value in pairs(template or {}) do
            if key == "add_player_buff" then
                player_buffs[#player_buffs + 1] = value
            else
                modifiers[key] = value
            end
        end
    end
    return modifiers, player_buffs
end

-- Stands in for GameModeExtensionHavoc, with its logic for the calls that reach it in a drill.
local function new_extension(modifiers, rank)
    local extension = {}

    function extension:get_modifier_value(name)
        return modifiers[name]
    end

    function extension:get_current_rank()
        return rank
    end

    function extension:get_power_level_modifier()
        return 1 + (modifiers.melee_minion_power_level_modifier or 0)
    end

    function extension:get_minion_health_modifier(breed)
        local tags = breed.tags or {}
        local modifier = 0
        if tags.elite then modifier = modifier + (modifiers.modify_elite_health or 0) end
        if tags.special then modifier = modifier + (modifiers.modify_special_health or 0) end
        if tags.interrupter then modifier = modifier + (modifiers.modify_special_health or 0) end
        if tags.monster then modifier = modifier + (modifiers.modify_monster_health or 0) end
        if tags.horde then modifier = modifier + (modifiers.modify_horde_health or 0) end
        return modifier
    end

    function extension:get_havoc_pickup_overrides()
        return nil
    end

    return extension
end

function mod.havoc_extension()
    return active and active.extension
end

-- ------------------------------------------------------------------- the drill

-- Before the spawns, because enemy health is read at spawn. Returns nothing outside Havoc.
function mod.havoc_begin(difficulty)
    active = nil
    if not difficulty.rank then return end
    local modifiers, player_buffs = rank_modifiers(difficulty.rank)
    active = {
        extension = new_extension(modifiers, difficulty.rank),
        player_buffs = player_buffs,
        rank = difficulty.rank,
        fading_light = value_of("fading_light", 0),
        stims = value_of("stims", 0),
        counts = {},
    }
end

function mod.havoc_replace_breed(breed_name)
    if not active then return breed_name end
    for _, modifier in ipairs(mod.catalog.havoc_modifiers) do
        local replacement = modifier.replace and value_of(modifier.id, 0) > 0 and modifier.replace[breed_name]
        if replacement then return replacement end
    end
    return breed_name
end

local function stim_buff_for(breed_name)
    local color = STIM_COLORS[active.stims - 1] or STIM_COLORS[math.random(#STIM_COLORS)]
    return (OGRYN_STIM_BREEDS[breed_name] and "ogryn_" or "") .. "mutator_stimmed_minion_" .. color
end

local function add_buff(unit, buff_name, stacks)
    local buff_extension = ScriptUnit.extension(unit, "buff_system")
    local t = Managers.time:time("gameplay")
    if stacks and stacks > 1 then
        buff_extension:add_internally_controlled_buff_with_stacks(buff_name, stacks, t)
    else
        buff_extension:add_internally_controlled_buff(buff_name, t)
    end
end

-- What _on_minion_unit_spawned does on the real extension.
local function apply_rank(unit, breed)
    local tags = breed.tags or {}
    local extension = active.extension
    local hit_mass_modifier = tags.horde and extension:get_modifier_value("modify_horde_hit_mass") or 0
    if hit_mass_modifier > 0 then
        local health_extension = ScriptUnit.extension(unit, "health_system")
        health_extension:set_hit_mass(health_extension:hit_mass() * (1 + hit_mass_modifier))
    end
    local buffs = {}
    if tags.melee then
        buffs[#buffs + 1] = extension:get_modifier_value("melee_minion_attack_speed_buff")
        buffs[#buffs + 1] = extension:get_modifier_value("melee_minion_permanent_damage_buff")
    end
    if (tags.far or tags.close) and not tags.exclude_for_havoc_speed_buff then
        buffs[#buffs + 1] = extension:get_modifier_value("ranged_minion_attack_speed_buff")
    end
    for _, buff_name in ipairs(buffs) do add_buff(unit, buff_name) end
end

local function can_have(modifier, breed_name)
    local LocalSettings = mod:original_require("scripts/settings/havoc/havoc_mutator_local_settings")
    local chance = LocalSettings[modifier.chances].breed_chances[breed_name]
    return chance ~= nil and chance ~= 0
end

local function apply_player_penalties()
    local player_unit = Managers.player:local_player(1).player_unit
    if value_of("player_penalties", 1) == 0 or not ALIVE[player_unit] then return end
    local FixedFrame = mod:original_require("scripts/utilities/fixed_frame")
    local buff_extension = ScriptUnit.extension(player_unit, "buff_system")
    local health = ScriptUnit.extension(player_unit, "health_system")
    local toughness = ScriptUnit.has_extension(player_unit, "toughness_system")
    local t = FixedFrame.get_latest_fixed_time()
    local health_before, toughness_before = health:max_health(), toughness and toughness:max_toughness()
    local added = {}
    for _, buff_name in ipairs(active.player_buffs) do
        local _, local_index, component_index = buff_extension:add_externally_controlled_buff(buff_name, t)
        added[#added + 1] = { local_index = local_index, component_index = component_index }
    end
    buff_extension:_update_stat_buffs_and_keywords(t)
    active.added_penalties = added
    active.penalty_text = {}
    if toughness then
        active.penalty_text[#active.penalty_text + 1] = mod:localize("havoc_penalty_toughness", toughness_before, toughness:max_toughness())
    end
    active.penalty_text[#active.penalty_text + 1] = mod:localize("havoc_penalty_health", health_before, health:max_health())
    mod.dlog("havoc player penalties: %d buffs, %s", #added, table.concat(active.penalty_text, ", "))
end

-- Before the player is restored, so they end at their normal maximums.
function mod.havoc_remove_penalties()
    local added = active and active.added_penalties
    if not added then return end
    active.added_penalties = nil
    local player_unit = Managers.player:local_player(1).player_unit
    if not player_unit or not ALIVE[player_unit] then return end
    local FixedFrame = mod:original_require("scripts/utilities/fixed_frame")
    local buff_extension = ScriptUnit.extension(player_unit, "buff_system")
    for _, buff in ipairs(added) do
        buff_extension:remove_externally_controlled_buff(buff.local_index, buff.component_index)
    end
    buff_extension:_update_stat_buffs_and_keywords(FixedFrame.get_latest_fixed_time())
end

-- When the timer starts, like Build State.
function mod.havoc_apply(units, hostile)
    if not active then return end
    apply_player_penalties()
    local Blackboard = mod:original_require("scripts/extension_systems/blackboard/utilities/blackboard")
    local chosen = {}
    for _, modifier in ipairs(mod.catalog.havoc_modifiers) do
        local value = value_of(modifier.id, 0)
        if value > 0 and modifier.buff then
            chosen[#chosen + 1] = { modifier = modifier, value = value, applied = 0 }
        end
    end
    active.modifiers, active.pending_stims, active.num_stims, active.total = chosen, {}, 0, 0

    for unit in pairs(units) do
        -- One shot during the countdown is dead by now, and a dead minion has lost its navigation
        -- extension, which Rotten Armour's start function reads.
        if ALIVE[unit] and HEALTH_ALIVE[unit] then
            active.total = active.total + 1
            local breed = ScriptUnit.extension(unit, "unit_data_system"):breed()
            apply_rank(unit, breed)
            for _, entry in ipairs(chosen) do
                if can_have(entry.modifier, breed.name) then
                    add_buff(unit, entry.modifier.buff, entry.modifier.max_stacks and entry.value)
                    entry.applied = entry.applied + 1
                end
            end
            local blackboard = BLACKBOARDS[unit]
            if active.stims > 0 and blackboard and blackboard.stim then
                active.num_stims = active.num_stims + 1
                if hostile then
                    Blackboard.write_component(blackboard, "stim").can_use_stim = true
                    active.pending_stims[unit] = breed.name
                else
                    add_buff(unit, stim_buff_for(breed.name))
                end
            end
        end
    end
    active.stim_deadline_t = Managers.time:time("main") + STIM_DEADLINE
end

-- Hostile enemies that haven't used their stim, usually because they can't see the player yet.
function mod.havoc_update()
    if not active or not active.pending_stims or next(active.pending_stims) == nil then return end
    local past_deadline = Managers.time:time("main") >= active.stim_deadline_t
    for unit, breed_name in pairs(active.pending_stims) do
        if not ALIVE[unit] or not HEALTH_ALIVE[unit] then
            active.pending_stims[unit] = nil
        else
            local blackboard = BLACKBOARDS[unit]
            local has_stim = ScriptUnit.extension(unit, "buff_system"):has_keyword("stimmed")
            if has_stim then
                active.pending_stims[unit] = nil
            elseif past_deadline and not blackboard.stim.currently_using_stim then
                local Blackboard = mod:original_require("scripts/extension_systems/blackboard/utilities/blackboard")
                Blackboard.write_component(blackboard, "stim").can_use_stim = false
                add_buff(unit, stim_buff_for(breed_name))
                active.pending_stims[unit] = nil
            end
        end
    end
end

-- The stim action picks from action_data.stim_buffs, so give it a list of one.
function mod.havoc_stim_action(unit, breed, action_data)
    if not active or not active.pending_stims or not active.pending_stims[unit] or active.stims == 1 then
        return action_data
    end
    return setmetatable({ stim_buffs = { stim_buff_for(breed.name) } }, { __index = action_data })
end

-- For the report and its comparison key. Says what actually landed, so an effect with no
-- eligible enemies in this scenario doesn't look like it did something.
function mod.havoc_summary()
    if not active then return "" end
    local parts = { mod:localize("havoc_rank", active.rank) }
    if active.fading_light > 0 then parts[#parts + 1] = fading_name(active.fading_light) end
    for _, text in ipairs(active.penalty_text or {}) do parts[#parts + 1] = text end
    if active.stims > 0 then
        parts[#parts + 1] = string.format("%s: %s %d/%d", stims_name(), stim_name(active.stims), active.num_stims or 0, active.total or 0)
    end
    for _, entry in ipairs(active.modifiers or {}) do
        local stacks = entry.modifier.max_stacks and string.format(" x%d", entry.value) or ""
        parts[#parts + 1] = string.format("%s%s %d/%d", modifier_name(entry.modifier), stacks, entry.applied, active.total)
    end
    return table.concat(parts, ", ")
end

function mod.havoc_end()
    active = nil
end
