local mod = get_mod("LoadoutAnalyzer")

-- ---------------------------------------------------------------------------
-- Coherency: pretend partners for a drill, each with an aura from the talent trees.
--
-- Partners aren't units, because many talents call into every unit in coherency and
-- would crash on a fake one. Two game functions are hooked instead:
--   - _calculate_should_be_active_buffs gets each partner's buffs, so the game adds and
--     removes them itself, and they stack or not as they would from a real player.
--   - num_units_in_coherency counts the partners.
-- in_coherence_units stays real, so talents that act on allies have nobody to act on.
-- ---------------------------------------------------------------------------

local OFF = "off"
local NUM_PARTNERS = 3

local auras_by_id = {}
for _, group in ipairs(mod.catalog.coherency_groups) do
    for _, aura in ipairs(group.auras) do auras_by_id[aura.id] = aura end
end

-- Set for the length of a drill.
local active_unit, active_auras

function mod.coherency_num_partners()
    return NUM_PARTNERS
end

local function saved_partners()
    return mod:get("drill_coherency") or {}
end

-- The aura chosen for a partner, or nil for Off.
function mod.coherency_partner(slot)
    return auras_by_id[saved_partners()[slot]]
end

function mod.coherency_set(slot, aura_id)
    -- false rather than nil, so a saved table never has holes.
    local saved = saved_partners()
    saved[slot] = aura_id ~= OFF and aura_id or false
    mod:set("drill_coherency", saved)
end

-- One entry per partner that isn't Off.
function mod.coherency_chosen()
    local auras = {}
    for slot = 1, NUM_PARTNERS do
        auras[#auras + 1] = mod.coherency_partner(slot)
    end
    return auras
end

-- As _add_buff_to_lists in UnitCoherencyExtension: buffs with a coherency_id count once,
-- and the lowest priority number of that id wins.
local function add_buff(active, buff_name)
    local BuffTemplates = mod:original_require("scripts/settings/buff/buff_templates")
    local template = BuffTemplates[buff_name]
    if not template then return end
    local coherency_id = template.coherency_id
    if not coherency_id then
        active[buff_name] = (active[buff_name] or 0) + 1
        return
    end
    local priority = template.coherency_priority or math.huge
    for other_name in pairs(active) do
        local other = BuffTemplates[other_name]
        if other and other.coherency_id == coherency_id then
            if (other.coherency_priority or math.huge) <= priority then return end
            active[other_name] = nil
            break
        end
    end
    active[buff_name] = 1
end

function mod.coherency_add_buffs(extension, active)
    if extension._unit ~= active_unit then return end
    for _, aura in ipairs(active_auras) do
        -- What every player brings, such as the toughness regen.
        for _, buff_name in pairs(extension:buff_template_names()) do add_buff(active, buff_name) end
        for _, buff_name in ipairs(aura.buffs) do add_buff(active, buff_name) end
    end
end

function mod.coherency_extra_units(extension)
    return extension._unit == active_unit and #active_auras or 0
end

local function update_buffs(player_unit)
    local extension = ALIVE[player_unit] and ScriptUnit.has_extension(player_unit, "coherency_system")
    if not extension then return end
    local FixedFrame = mod:original_require("scripts/utilities/fixed_frame")
    -- A buff the player already has gains one stack per call, because real partners arrive
    -- one at a time.
    for _ = 1, NUM_PARTNERS do
        extension:update_active_buffs(FixedFrame.get_latest_fixed_time())
    end
end

function mod.coherency_begin(player_unit)
    local auras = mod.coherency_chosen()
    if #auras == 0 then return end
    active_unit, active_auras = player_unit, auras
    update_buffs(player_unit)
    mod.dlog("coherency: %d partners", #auras)
end

function mod.coherency_end()
    if not active_unit then return end
    local player_unit = active_unit
    active_unit, active_auras = nil, nil
    update_buffs(player_unit)
end

-- The game state is going away, and the buffs with it.
function mod.coherency_abort()
    active_unit, active_auras = nil, nil
end
