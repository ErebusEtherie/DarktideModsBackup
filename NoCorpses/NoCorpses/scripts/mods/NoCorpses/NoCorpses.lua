local mod = get_mod("NoCorpses")
local Unit = Unit
local ScriptUnit = ScriptUnit
local is_local_player_unit

mod.version = "1.5.7-TwinNativeSafe"

local Breed = nil
pcall(function()
    Breed = require("scripts/utilities/breed")
end)

local ALIVE = rawget(_G, "ALIVE")
local BLACKBOARDS = rawget(_G, "BLACKBOARDS")

local function is_unit_alive(unit)
    if not unit then
        return false
    end

    if ALIVE ~= nil then
        return ALIVE[unit] == true
    end

    if Unit and Unit.alive then
        local ok, alive = pcall(Unit.alive, unit)
        if ok then
            return alive == true
        end
    end

    return false
end

local function is_unit_deleted_handle(unit)
    if not unit then
        return false
    end

    local ok, unit_string = pcall(tostring, unit)
    return ok
        and type(unit_string) == "string"
        and string.find(unit_string, "(deleted)", 1, true) ~= nil
end

local function safe_get_unit_extension(unit, system_name)
    if not unit or type(unit) ~= "userdata" or not system_name or not ScriptUnit then
        return nil
    end

    local extension = nil
    local ok = pcall(function()
        if ScriptUnit.has_extension then
            extension = ScriptUnit.has_extension(unit, system_name)
        elseif ScriptUnit.extension then
            extension = ScriptUnit.extension(unit, system_name)
        end
    end)

    if ok then
        return extension
    end

    return nil
end

-- Twins are excluded even during apparent death signals; their visibility
-- and cleanup remain owned by the encounter.
-- These breeds must stay entirely on the game's native death path. The Beast
-- of Nurgle explodes during its delayed death action, so hiding or removing it
-- early can break both the presentation and the gameplay event.
local NATIVE_ONLY_CORPSE_BREEDS = {
    chaos_beast_of_nurgle = true,
    renegade_twin_captain = true,
    renegade_twin_captain_two = true,
}

local function get_unit_breed_name(unit, unit_data)
    unit_data = unit_data or safe_get_unit_extension(unit, "unit_data_system")

    if not unit_data or type(unit_data.breed_name) ~= "function" then
        return nil
    end

    local ok, breed_name = pcall(unit_data.breed_name, unit_data)
    if ok and type(breed_name) == "string" then
        return breed_name
    end

    return nil
end

-- Remember positive identifications after native teardown removes extensions.
-- Never cache unknown units: unit_data may become available later.
local native_only_units = setmetatable({}, { __mode = "k" })
local function is_native_only_unit(unit)
    if not unit then
        return false
    end
    if native_only_units[unit] then
        return true
    end
    local breed_name = get_unit_breed_name(unit)
    if not breed_name and BLACKBOARDS then
        local bb = BLACKBOARDS[unit]
        local breed = bb and bb.breed
        breed_name = breed and breed.name
    end
    if breed_name and NATIVE_ONLY_CORPSE_BREEDS[breed_name] then
        native_only_units[unit] = true
        return true
    end
    return false
end

local function set_single_unit_visibility(unit, visible)
    if type(unit) ~= "userdata"
        or not Unit
        or type(Unit.set_unit_visibility) ~= "function"
        or is_unit_deleted_handle(unit) then
        return
    end

    -- Do not gate this on ALIVE. A dying unit can leave ALIVE before its
    -- renderable disappears, which is exactly the visible corpse flash this
    -- test build is intended to suppress.
    pcall(Unit.set_unit_visibility, unit, visible, true)
end

local function set_attached_units_visibility(unit, visible)
    if type(unit) ~= "userdata" or is_unit_deleted_handle(unit) then
        return
    end

    -- Equipment and gore pieces are separate units, so hiding only the base
    -- minion can leave weapons, armour, limbs or stumps visibly floating.
    local visual_loadout_extension = safe_get_unit_extension(unit, "visual_loadout_system")
    if visual_loadout_extension then
        if type(visual_loadout_extension.slot_items) == "function" then
            local ok, slots = pcall(visual_loadout_extension.slot_items, visual_loadout_extension)
            if ok and type(slots) == "table" then
                for _, slot_data in pairs(slots) do
                    if type(slot_data) == "table" then
                        set_single_unit_visibility(slot_data.unit, visible)

                        local attachments = slot_data.attachments
                        if type(attachments) == "table" then
                            for _, attachment_unit in pairs(attachments) do
                                set_single_unit_visibility(attachment_unit, visible)
                            end
                        end
                    end
                end
            end
        end

        local gibbing = visual_loadout_extension._minion_gibbing
        if type(gibbing) == "table" then
            local gibs = gibbing._gibs
            if type(gibs) == "table" then
                for _, gib_units in pairs(gibs) do
                    if type(gib_units) == "table" then
                        for _, gib_unit in pairs(gib_units) do
                            set_single_unit_visibility(gib_unit, visible)
                        end
                    end
                end
            end

            local flesh_gibs = gibbing._flesh_gibs
            if type(flesh_gibs) == "table" then
                for _, flesh_gib_unit in pairs(flesh_gibs) do
                    set_single_unit_visibility(flesh_gib_unit, visible)
                end
            end
        end
    end

    local dissolve_extension = safe_get_unit_extension(unit, "dissolve_system")
    local stump_units = dissolve_extension and dissolve_extension._stump_units
    if type(stump_units) == "table" then
        for _, stump_unit in pairs(stump_units) do
            set_single_unit_visibility(stump_unit, visible)
        end
    end
end

local function hide_unit(unit)
    if is_native_only_unit(unit) then return end
    set_single_unit_visibility(unit, false)
    set_attached_units_visibility(unit, false)
end

local function show_unit(unit)
    if is_native_only_unit(unit) then return end
    if is_unit_alive(unit) then
        set_single_unit_visibility(unit, true)
        set_attached_units_visibility(unit, true)
    end
end

local function _noc_now()
    return (mod and mod._noc_kill_marker_time) or 0
end

local ENABLED_SETTING_ID = "enabled"
local REMOVE_REGULAR_SETTING_ID = "remove_regular"
local REMOVE_ELITE_SETTING_ID = "remove_elite"
local REMOVE_SPECIALIST_SETTING_ID = "remove_specialist"
local REMOVE_BOSS_SETTING_ID = "remove_boss"

local REGULAR_DELAY_SETTING_ID = "regular_delay"
local ELITE_DELAY_SETTING_ID = "elite_delay"
local SPECIALIST_DELAY_SETTING_ID = "specialist_delay"
local BOSS_DELAY_SETTING_ID = "boss_delay"

-- Stability guard from NoCorpses_fixed:
-- keep the corpse hidden immediately, but never destroy a just-created ragdoll
-- in the same frame. Immediate engine-level deletion can leave physics/scene
-- queries with stale objects and cause Access Violation crashes.
local MIN_RAGDOLL_REMOVE_DELAY = 0.25
local RAGDOLL_REMOVE_RETRY_DELAY = 0.25
local MAX_RAGDOLL_REMOVALS_PER_FRAME = 8
local MAX_HIDDEN_UNIT_TRACKING_AGE = 12

-- Run candidate matching, retries, and corpse fallback scans in throttled batches.
local MATCH_POLL_INTERVAL = 0.08
local MARKER_RETRY_POLL_INTERVAL = 0.08
local MAX_MARKER_RETRIES_PER_TICK = 8
local HUSK_DEATH_SCAN_INTERVAL = 0.12

local Vector3 = Vector3
local Color = Color
local World = World
local Managers = Managers
local math_floor = math.floor
local math_clamp = math.clamp or function(value, min, max)
    if value < min then
        return min
    elseif value > max then
        return max
    end
    return value
end

local function is_unit_marked_for_deletion(unit)
    local unit_spawner = Managers and Managers.state and Managers.state.unit_spawner
    if not unit_spawner or type(unit_spawner.is_marked_for_deletion) ~= "function" then
        return false
    end

    local ok, marked = pcall(unit_spawner.is_marked_for_deletion, unit_spawner, unit)
    return ok and marked == true
end

local unit_categories = mod:io_dofile("NoCorpses/scripts/mods/NoCorpses/NoCorpses_unit_categories")

local breed_category_cache = {}

local _unit_info_cache = {}

local function get_category_flags_for_unit(unit)
    if not unit or not unit_categories then
        return nil
    end

    local unit_data = safe_get_unit_extension(unit, "unit_data_system")

    if not unit_data or not unit_data.breed_name then
        return nil
    end

    local breed_name = get_unit_breed_name(unit, unit_data)

    if breed_name then
        local cached = breed_category_cache[breed_name]
        if cached ~= nil then
            return cached
        end
    end

    local categories = breed_name and unit_categories[breed_name] or nil
    local flags = {
        regular = false,
        elite = false,
        specialist = false,
        boss = false,
    }

    if categories then
        for i = 1, #categories do
            local cat = categories[i]
            if cat == "regular" then
                flags.regular = true
            elseif cat == "elite" then
                flags.elite = true
            elseif cat == "specialist" then
                flags.specialist = true
            elseif cat == "boss" then
                flags.boss = true
            end
        end

        if breed_name then
            breed_category_cache[breed_name] = flags
        end

        return flags
    end

    local ok_breed, breed = pcall(unit_data.breed, unit_data)
    local tags = ok_breed and breed and breed.tags or nil
    if tags then
        flags.boss = tags.monster == true
        flags.elite = tags.elite == true
        flags.specialist = tags.special == true
        flags.regular = not flags.boss and not flags.elite and not flags.specialist

        if breed_name then
            breed_category_cache[breed_name] = flags
        end

        return flags
    end

    if breed_name then
        breed_category_cache[breed_name] = false
    end

    return false
end

local function _noc_is_finite_number(value)
    return type(value) == "number"
        and value == value
        and value ~= math.huge
        and value ~= -math.huge
end

local function _noc_position_components(value)
    if value == nil then
        return nil
    end

    local candidate = value

    for _ = 1, 2 do
        local ok_member, unbox = pcall(function()
            return candidate.unbox
        end)

        if not ok_member or type(unbox) ~= "function" then
            break
        end

        local ok_unbox, unboxed = pcall(unbox, candidate)
        if not ok_unbox or unboxed == nil or unboxed == candidate then
            break
        end

        candidate = unboxed
    end

    if Vector3 and Vector3.to_elements then
        local ok, x, y, z = pcall(Vector3.to_elements, candidate)
        if ok and _noc_is_finite_number(x) and _noc_is_finite_number(y) and _noc_is_finite_number(z) then
            return x, y, z
        end
    end

    local ok, x, y, z = pcall(function()
        local px = candidate[1]
        local py = candidate[2]
        local pz = candidate[3]

        if px == nil then
            px = candidate.x
        end
        if py == nil then
            py = candidate.y
        end
        if pz == nil then
            pz = candidate.z
        end

        return px, py, pz
    end)

    if ok and _noc_is_finite_number(x) and _noc_is_finite_number(y) and _noc_is_finite_number(z) then
        return x, y, z
    end

    return nil
end

local function _noc_normalize_position(value)
    local x, y, z = _noc_position_components(value)
    if x == nil or not Vector3 then
        return nil
    end

    local ok, position = pcall(Vector3, x, y, z)
    if ok then
        return position
    end

    return nil
end

local function safe_get_unit_position(unit)
    if not unit or type(unit) ~= "userdata" then
        return nil
    end

    local ok, pos = pcall(Unit.world_position, unit, 1)
    if ok and pos then
        return _noc_normalize_position(pos)
    end

    if Unit.local_position then
        ok, pos = pcall(Unit.local_position, unit, 1)
        if ok and pos then
            return _noc_normalize_position(pos)
        end
    end

    return nil
end

local function get_unit_category_key_only(unit)
    local flags = get_category_flags_for_unit(unit)
    if not flags then
        return "unknown"
    end

    if flags.boss then
        return "boss"
    end
    if flags.specialist then
        return "specialist"
    end
    if flags.elite then
        return "elite"
    end
    if flags.regular then
        return "regular"
    end

    return "unknown"
end

local function evaluate_unit_removal(unit)

    if is_native_only_unit(unit) then
        return "native_only", false
    end

    if not mod:get(ENABLED_SETTING_ID) then
        return nil, false
    end

    local flags = get_category_flags_for_unit(unit)

    if not flags then
        -- Unknown units can be map scripts, objectives, or temporary encounter
        -- actors. Keep them untouched instead of treating every unknown as a
        -- disposable corpse.
        return "unknown", false
    end

    local remove_regular = mod:get(REMOVE_REGULAR_SETTING_ID)
    local remove_elite = mod:get(REMOVE_ELITE_SETTING_ID)
    local remove_specialist = mod:get(REMOVE_SPECIALIST_SETTING_ID)
    local remove_boss = mod:get(REMOVE_BOSS_SETTING_ID)

    if flags.boss then
        return "boss", remove_boss == true
    end

    if flags.specialist then
        return "specialist", remove_specialist == true
    end

    if flags.elite then
        return "elite", remove_elite == true
    end

    if flags.regular then
        return "regular", remove_regular == true
    end

    return "unknown", false
end

local function should_remove_unit(unit)
    local _, should_remove = evaluate_unit_removal(unit)
    return should_remove
end

local function _normalize_ragdoll_remove_delay(value)
    if type(value) ~= "number" then
        value = 0
    end

    if value < MIN_RAGDOLL_REMOVE_DELAY then
        return MIN_RAGDOLL_REMOVE_DELAY
    end

    return value
end

local function get_delay_for_category(category_key)
    local delay = 0

    if category_key == "regular" then
        delay = mod:get(REGULAR_DELAY_SETTING_ID) or 0
    elseif category_key == "elite" then
        delay = mod:get(ELITE_DELAY_SETTING_ID) or 0
    elseif category_key == "specialist" then
        delay = mod:get(SPECIALIST_DELAY_SETTING_ID) or 0
    elseif category_key == "boss" then
        delay = mod:get(BOSS_DELAY_SETTING_ID) or 0
    end

    return _normalize_ragdoll_remove_delay(delay)
end

local function get_vanilla_max_ragdolls()
    local max_ragdolls = nil

    if Application and type(Application.user_setting) == "function" then
        local ok, value = pcall(Application.user_setting, "performance_settings", "max_ragdolls")
        if ok then
            max_ragdolls = value
        end
    end

    if type(max_ragdolls) ~= "number" then
        local game_parameters = rawget(_G, "GameParameters")
        max_ragdolls = game_parameters and game_parameters.default_max_ragdolls or 10
    end

    if type(max_ragdolls) ~= "number" or max_ragdolls < 0 then
        max_ragdolls = 10
    end

    return math_floor(max_ragdolls)
end

local function remove_registered_ragdoll_safely(manager, unit)
    if not manager or not unit or is_native_only_unit(unit) then
        return false
    end

    if type(manager.remove_ragdoll_safe) == "function" then
        return pcall(manager.remove_ragdoll_safe, manager, unit)
    end

    if type(manager._remove_ragdoll) == "function" then
        return pcall(manager._remove_ragdoll, manager, unit)
    end

    return false
end

-- Enabled categories are physically removed before they can contribute to the
-- game's ragdoll cap. Count every native ragdoll creation virtually so opted-out
-- categories still age out at the same point they would without this mod.
local function evict_expired_native_visible_ragdolls()
    if mod:get(ENABLED_SETTING_ID) ~= true then
        return
    end

    local registry = mod._noc_ragdoll_registry
    if not registry then
        return
    end

    local current_sequence = mod._noc_ragdoll_sequence or 0
    local max_ragdolls = get_vanilla_max_ragdolls()

    for unit, entry in pairs(registry) do
        if is_native_only_unit(unit) or not is_unit_alive(unit) or is_unit_marked_for_deletion(unit) then
            registry[unit] = nil
        elseif entry
            and entry.native_visible == true
            and type(entry.spawn_sequence) == "number"
            and current_sequence - entry.spawn_sequence >= max_ragdolls then
            if type(mod.noc_queue_remove) == "function" then
                mod:noc_queue_remove(unit)
            end

            if remove_registered_ragdoll_safely(entry.manager, unit) then
                entry.native_visible = false
                registry[unit] = nil
            end
        end
    end
end

local function is_minion_unit_for_instant_hide(unit)
    if type(unit) ~= "userdata" or not Breed or type(Breed.is_minion) ~= "function" then
        return false
    end

    local unit_data = safe_get_unit_extension(unit, "unit_data_system")
    if not unit_data or type(unit_data.breed) ~= "function" then
        return false
    end

    local ok_breed, breed = pcall(unit_data.breed, unit_data)
    if not ok_breed or not breed then
        return false
    end

    local ok_minion, is_minion = pcall(Breed.is_minion, breed)
    return ok_minion and is_minion == true
end

local function get_instant_hide_context(unit)
    if not is_minion_unit_for_instant_hide(unit) then
        return nil, false
    end

    local category_key, should_remove = evaluate_unit_removal(unit)
    if category_key == "unknown" then
        return category_key, false
    end

    return category_key, should_remove == true
end

local function keep_dead_unit_hidden(unit, category_key, should_remove, manager)
    if type(unit) ~= "userdata" or should_remove ~= true or is_unit_deleted_handle(unit)
        or is_native_only_unit(unit) then
        return false
    end

    hide_unit(unit)

    -- Start tracking at the earliest death signal, even before a ragdoll manager
    -- exists. create_ragdoll will attach the manager later; until then update()
    -- keeps the body and any newly spawned gore pieces hidden.
    if type(mod.noc_queue_upsert) == "function" then
        local delay = get_delay_for_category(category_key)
        pcall(mod.noc_queue_upsert, mod, manager, unit, delay)
    end

    return true
end

local function hide_dead_unit_immediately(unit, manager)
    local category_key, should_remove = get_instant_hide_context(unit)
    return keep_dead_unit_hidden(unit, category_key, should_remove, manager)
end

local function get_health_kill_context(unit)
    if not unit or type(unit) ~= "userdata" then
        return nil, nil
    end

    local health_extension = safe_get_unit_extension(unit, "health_system")

    if not health_extension then
        return nil, nil
    end

    local attacker = nil
    if health_extension.last_damaging_unit then
        local ok_attacker, value = pcall(health_extension.last_damaging_unit, health_extension)
        if ok_attacker then
            attacker = value
        end
    end

    local hit_pos = nil
    if health_extension.last_hit_world_position then
        local ok_pos, value = pcall(health_extension.last_hit_world_position, health_extension)
        if ok_pos then
            hit_pos = value
        end
    end

    return attacker, hit_pos
end

local function precache_unit_info(unit, attacking_unit, hit_world_position)
    if not unit or type(unit) ~= "userdata" then
        return
    end

    local info = _unit_info_cache[unit]
    if not info then
        info = {}
        _unit_info_cache[unit] = info
    end

    info.last_update_t = _noc_now()

    if not info.category_key or info.category_key == "unknown" then
        local cat = get_unit_category_key_only(unit)
        if cat and cat ~= "unknown" then
            info.category_key = cat
        end
    end

    local health_attacker, health_hit_pos = get_health_kill_context(unit)

    local latest_attacker = attacking_unit or health_attacker
    if latest_attacker then
        info.attacker = latest_attacker
        info.last_damage_attacker = latest_attacker
        info.last_damage_is_local = (is_local_player_unit ~= nil and is_local_player_unit(latest_attacker) == true)
    end

    local position = safe_get_unit_position(unit)
        or _noc_normalize_position(hit_world_position)
        or _noc_normalize_position(health_hit_pos)
    if position then
        info.position = position
    end
end

local function get_cached_category(unit)
    local info = unit and _unit_info_cache[unit]
    return info and info.category_key or nil
end

local function get_cached_position(unit)
    local info = unit and _unit_info_cache[unit]
    if not info then
        return nil
    end

    local position = _noc_normalize_position(info.position)
    if info.position and not position then
        info.position = nil
    end

    return position
end

local function get_cached_attacker(unit)
    local info = unit and _unit_info_cache[unit]
    return info and info.attacker or nil
end

local function get_cached_last_damage_attacker(unit)
    local info = unit and _unit_info_cache[unit]
    return info and info.last_damage_attacker or nil
end

local function get_cached_confirmed_attacker(unit)
    local info = unit and _unit_info_cache[unit]
    return info and info.confirmed_attacker or nil
end

local function get_cached_last_damage_is_local(unit)
    local info = unit and _unit_info_cache[unit]
    return info and info.last_damage_is_local or false
end

local function get_cached_is_local_kill(unit)
    local info = unit and _unit_info_cache[unit]
    return info and info.is_local_kill or false
end

local function resolve_category_key(unit, category_key)
    if category_key and category_key ~= "unknown" then
        return category_key
    end

    local cached = get_cached_category(unit)
    if cached and cached ~= "unknown" then
        return cached
    end

    if unit and type(unit) == "userdata" then
        local direct = get_unit_category_key_only(unit)
        if direct and direct ~= "unknown" then
            return direct
        end
    end

    return category_key
end

local function is_marker_category(category_key)
    return category_key == "elite" or category_key == "specialist"
end

local function is_marker_category_enabled(category_key)
    if category_key == "elite" or category_key == "specialist" then
        return mod:get("x_marker_color_by_category") == true
    end

    return false
end

local _pending_local_kill_signals = {}

local _SIGNAL_WINDOW = 18.0
local _SIGNAL_MATCH_RADIUS = 10.0
local _SIGNAL_FALLBACK_WINDOW = 1.5

local _local_player_damage_record = {}
local _DAMAGE_RECORD_WINDOW = 30.0

local _local_player_warpfire_contact_record = {}

local _WARPFIRE_CONTACT_WINDOW = 30.0
local _WARPFIRE_SIGNAL_RADIUS = 8.0
local _WARPFIRE_SIGNAL_NO_POSITION_WINDOW = 1.2
local _WARPFIRE_DOT_TO_DEATH_WINDOW = 18.0

local _pending_dead_marker_candidates = {}

local _DEAD_CANDIDATE_WINDOW = 10.0
local _DEAD_SIGNAL_MATCH_WINDOW = 6.0
local _DEAD_CANDIDATE_MATCH_RADIUS = 8.0
local _DEAD_CANDIDATE_SCORE_MARGIN = 0.2
local _LOCAL_DAMAGE_TO_DEATH_WINDOW = 4.0
local _WARPFIRE_TO_DEATH_WINDOW = 18.0

local _PROFILE_SIGNAL_MATCH_WINDOW = 2.25
local _PROFILE_SIGNAL_MATCH_RADIUS = 14.0

local local_player_hit_unit_recently
local local_player_warpfire_contact_recently
local consume_exact_local_kill_signal
local consume_local_kill_signal
local cleanup_pending_local_kills
local _upsert_dead_marker_candidate
local _try_match_pending_local_kill_candidates
local ensure_local_damage_evidence_from_health
local cache_confirmed_kill
local spawn_x_marker_for_unit
local _prune_local_kill_signals
local _distance_squared
local _recent_marked_units

local function _noc_damage_profile_name_from_id(damage_profile_id)
    local damage_profile_name = nil
    pcall(function()
        local NetworkLookup = rawget(_G, "NetworkLookup")
        if damage_profile_id and NetworkLookup and NetworkLookup.damage_profile_templates then
            damage_profile_name = NetworkLookup.damage_profile_templates[damage_profile_id]
        end
    end)
    return damage_profile_name
end

local function _noc_damage_profile_name_from_profile(damage_profile)
    if type(damage_profile) == "string" then
        return damage_profile
    end

    if type(damage_profile) == "table" then
        return damage_profile.name or damage_profile.damage_profile_name or damage_profile.profile_name
    end

    return nil
end

local _DIRECT_DAMAGE_KILL_WINDOW = 3.5

local _pending_marker_retries = {}
local _MARKER_RETRY_WINDOW = 8.0
local _MARKER_RETRY_INTERVAL = 0.05
local _MAX_MARKER_RETRY_ATTEMPTS = 24
local _candidate_match_in_progress = false

local function record_local_player_damage(unit, attacking_unit, hit_world_position)
    if not unit or type(unit) ~= "userdata" then
        return false
    end

    local position = safe_get_unit_position(unit)
        or _noc_normalize_position(hit_world_position)
        or get_cached_position(unit)

    _local_player_damage_record[unit] = {
        t = _noc_now(),
        position = position,
    }

    local info = _unit_info_cache[unit]
    if not info then
        info = {}
        _unit_info_cache[unit] = info
    end

    info.last_update_t = _noc_now()
    info.last_damage_is_local = true

    if attacking_unit then
        info.attacker = attacking_unit
        info.last_damage_attacker = attacking_unit
        mod._noc_last_attacker_cache[unit] = attacking_unit
    end

    if position then
        info.position = position
    end

    return true
end

local function record_local_player_warpfire_contact(unit, attacking_unit, hit_world_position, source)
    if not unit or type(unit) ~= "userdata" then
        return false
    end

    local position = safe_get_unit_position(unit)
        or _noc_normalize_position(hit_world_position)
        or get_cached_position(unit)

    local rec = _local_player_warpfire_contact_record[unit] or { sources = {} }
    rec.t = _noc_now()
    rec.position = position or rec.position
    rec.source = source or rec.source or "unknown"
    rec.sources = rec.sources or {}
    rec.sources[rec.source] = true
    _local_player_warpfire_contact_record[unit] = rec

    local info = _unit_info_cache[unit]
    if not info then
        info = {}
        _unit_info_cache[unit] = info
    end

    info.last_update_t = _noc_now()
    info.last_warpfire_contact_t = _noc_now()
    info.last_warpfire_contact_source = source or info.last_warpfire_contact_source

    if attacking_unit then
        info.attacker = attacking_unit
        info.last_damage_attacker = attacking_unit
        mod._noc_last_attacker_cache[unit] = attacking_unit
    end

    if position then
        info.position = position
    end

    return true
end

local function get_recent_local_warpfire_contact_entry(unit, window)
    if not unit then
        return nil, nil
    end

    local rec = _local_player_warpfire_contact_record[unit]
    if not rec then
        return nil, nil
    end

    local age = _noc_now() - (rec.t or 0)
    local max_age = window or _WARPFIRE_CONTACT_WINDOW

    if age <= max_age then
        return rec, age
    end

    return nil, age
end

local function confirm_local_player_kill(unit, attacking_unit, hit_world_position)
    if not unit or type(unit) ~= "userdata" then
        return false
    end

    record_local_player_damage(unit, attacking_unit, hit_world_position)

    local info = _unit_info_cache[unit]
    if not info then
        info = {}
        _unit_info_cache[unit] = info
    end

    info.last_update_t = _noc_now()
    info.is_local_kill = true
    info.last_damage_is_local = true

    if attacking_unit then
        info.attacker = attacking_unit
        info.confirmed_attacker = attacking_unit
        info.last_damage_attacker = attacking_unit
        mod._noc_last_attacker_cache[unit] = attacking_unit
    end

    local position = safe_get_unit_position(unit)
        or _noc_normalize_position(hit_world_position)
        or get_cached_position(unit)
    if position then
        info.position = position
        local rec = _local_player_damage_record[unit]
        if rec then
            rec.position = position
            rec.t = _noc_now()
        end
    end

    return true
end

local function get_unit_network_id(unit)
    if not unit or type(unit) ~= "userdata" then
        return nil
    end

    local unit_id = nil
    pcall(function()
        local unit_spawner = Managers and Managers.state and Managers.state.unit_spawner
        if unit_spawner and unit_spawner.game_object_id then
            unit_id = unit_spawner:game_object_id(unit)
        end
    end)

    return unit_id
end

local function get_local_player()
    local player_manager = Managers and Managers.player
    if not player_manager or type(player_manager.local_player_safe) ~= "function" then
        return nil
    end

    local ok, local_player = pcall(player_manager.local_player_safe, player_manager, 1)
    if not ok then
        return nil
    end

    return local_player
end

local function get_local_player_unit()
    local local_player = get_local_player()
    return local_player and local_player.player_unit or nil
end

local function is_explicit_other_player_attacker(attacking_unit)
    if not attacking_unit or not is_local_player_unit then
        return false
    end

    if is_local_player_unit(attacking_unit) then
        return false
    end

    local player_owner = nil
    pcall(function()
        local player_unit_spawn_manager = Managers and Managers.state and Managers.state.player_unit_spawn
        if player_unit_spawn_manager then
            player_owner = player_unit_spawn_manager:owner(attacking_unit)
        end
    end)

    return player_owner ~= nil
end

local function get_recent_local_damage_entry(unit, window)
    if not unit then
        return nil, nil
    end

    local rec = _local_player_damage_record[unit]
    if not rec then
        return nil, nil
    end

    local age = _noc_now() - (rec.t or 0)
    local max_age = window or _DAMAGE_RECORD_WINDOW

    if age <= max_age then
        return rec, age
    end

    return nil, age
end

local function _prune_dead_marker_candidates(now)
    for unit, entry in pairs(_pending_dead_marker_candidates) do
        local dead_t = entry and entry.dead_t or 0
        local expired = (now - dead_t) > _DEAD_CANDIDATE_WINDOW
        if expired or _recent_marked_units[unit] or get_cached_is_local_kill(unit) then
            _pending_dead_marker_candidates[unit] = nil
        end
    end
end

local function _get_candidate_position(entry)
    if not entry then
        return nil
    end

    return _noc_normalize_position(entry.position)
        or _noc_normalize_position(entry.damage_position)
        or _noc_normalize_position(entry.warpfire_position)
end

_upsert_dead_marker_candidate = function(unit, category_key, attacking_unit, fallback_position, optional_unit_id, source, damage_profile_name)
    if not unit or type(unit) ~= "userdata" then
        return nil
    end

    category_key = category_key or resolve_category_key(unit, get_unit_category_key_only(unit))
    if not is_marker_category(category_key) then
        return nil
    end

    local now = _noc_now()
    local entry = _pending_dead_marker_candidates[unit] or {
        unit = unit,
        sources = {},
    }

    entry.unit = unit
    entry.category_key = category_key
    entry.dead_t = now
    entry.position = safe_get_unit_position(unit)
        or _noc_normalize_position(fallback_position)
        or _noc_normalize_position(entry.position)
        or get_cached_position(unit)
    entry.unit_id = optional_unit_id or entry.unit_id or get_unit_network_id(unit)

    damage_profile_name = damage_profile_name and _noc_damage_profile_name_from_profile(damage_profile_name) or nil
    if damage_profile_name then
        entry.damage_profile_name = damage_profile_name
        entry.damage_profile_t = now
    end

    if attacking_unit then
        entry.attacking_unit = attacking_unit
    end

    if source then
        entry.source = source
        entry.sources[source] = true
    end

    local damage_rec, damage_age = get_recent_local_damage_entry(unit, _DAMAGE_RECORD_WINDOW)
    if damage_rec then
        entry.damage_t = damage_rec.t
        entry.damage_age = damage_age
        entry.damage_position = _noc_normalize_position(damage_rec.position) or _noc_normalize_position(entry.damage_position)
    end

    local warpfire_rec, warpfire_age = get_recent_local_warpfire_contact_entry(unit, _WARPFIRE_CONTACT_WINDOW)
    if warpfire_rec then
        entry.warpfire_t = warpfire_rec.t
        entry.warpfire_age = warpfire_age
        entry.warpfire_position = _noc_normalize_position(warpfire_rec.position) or _noc_normalize_position(entry.warpfire_position)

        entry.warpfire_source = warpfire_rec.source or entry.warpfire_source
        entry.warpfire_sources = warpfire_rec.sources or entry.warpfire_sources
    end

    local health_confirmed, health_attacker = ensure_local_damage_evidence_from_health(unit, entry.position)
    entry.health_local = health_attacker and is_local_player_unit and is_local_player_unit(health_attacker) or false
    entry.health_confirmed = health_confirmed or entry.health_confirmed
    if health_attacker then
        entry.health_attacker = health_attacker
    end

    _pending_dead_marker_candidates[unit] = entry
    return entry
end

local function _score_signal_candidate(signal, candidate)
    if not signal or not candidate or not candidate.unit then
        return nil, nil
    end

    if get_cached_is_local_kill(candidate.unit) or _recent_marked_units[candidate.unit] then
        return nil, nil
    end

    if candidate.attacking_unit and is_explicit_other_player_attacker(candidate.attacking_unit) then
        return nil, nil
    end

    local signal_t = signal.t or _noc_now()
    local dead_t = candidate.dead_t or signal_t
    local dead_dt = math.abs(signal_t - dead_t)
    if dead_dt > _DEAD_CANDIDATE_WINDOW then
        return nil, nil
    end

    local exact = false
    local score = dead_dt + 1

    if signal.unit_id and candidate.unit_id and signal.unit_id == candidate.unit_id then
        return dead_dt * 0.1, true
    elseif signal.unit_id then
        return nil, nil
    end

    local signal_position = signal.position
    local candidate_position = _get_candidate_position(candidate)
    if signal_position and candidate_position then
        local dist_sq = _distance_squared(signal_position, candidate_position)
        local max_sq = _DEAD_CANDIDATE_MATCH_RADIUS * _DEAD_CANDIDATE_MATCH_RADIUS
        if dist_sq ~= nil and dist_sq <= max_sq then
            score = math.min(score, dead_dt + dist_sq * 0.02)
            exact = true
        end
    end

    local eligible = false

    if signal.damage_profile_name and candidate.damage_profile_name and signal.damage_profile_name == candidate.damage_profile_name then
        local profile_dt = math.abs((signal.damage_profile_t or signal_t) - (candidate.damage_profile_t or dead_t))
        if profile_dt <= _PROFILE_SIGNAL_MATCH_WINDOW and dead_dt <= _PROFILE_SIGNAL_MATCH_WINDOW then
            local profile_position_ok = true
            if signal_position and candidate_position then
                local dist_sq = _distance_squared(signal_position, candidate_position)
                local max_sq = _PROFILE_SIGNAL_MATCH_RADIUS * _PROFILE_SIGNAL_MATCH_RADIUS
                profile_position_ok = dist_sq ~= nil and dist_sq <= max_sq
            end

            if profile_position_ok then
                eligible = true
                exact = true
                score = math.min(score, dead_dt + profile_dt * 0.25 + 0.12)
            end
        end
    end

    if candidate.health_local and dead_dt <= _DEAD_SIGNAL_MATCH_WINDOW then
        eligible = true
        score = math.min(score, dead_dt + 0.05)
    end

    if candidate.damage_t then
        local lag = dead_t - candidate.damage_t
        if lag >= -0.2 and lag <= _LOCAL_DAMAGE_TO_DEATH_WINDOW then
            eligible = true
            local damage_dt = math.abs(signal_t - candidate.damage_t)
            score = math.min(score, damage_dt * 0.4 + lag * 0.6 + 0.1)
        end
    end

    if candidate.warpfire_t then
        local lag = dead_t - candidate.warpfire_t
        local sources = candidate.warpfire_sources
        local has_server_warpfire_evidence = sources and (sources.warp_fire_rpc or sources.warp_fire_proc or sources.warp_fire_refresh or sources.attack_execute_warpfire)
        local warpfire_window = has_server_warpfire_evidence and _WARPFIRE_DOT_TO_DEATH_WINDOW or _WARPFIRE_TO_DEATH_WINDOW

        if lag >= -0.2 and lag <= warpfire_window then
            eligible = true
            local warpfire_dt = math.abs(signal_t - candidate.warpfire_t)
            local lag_penalty = math.min(math.max(lag, 0), warpfire_window) * 0.12
            local evidence_bonus = has_server_warpfire_evidence and 0.18 or 0.45
            score = math.min(score, warpfire_dt * 0.35 + lag_penalty + evidence_bonus)
        end
    end

    if not eligible and not exact then
        return nil, nil
    end

    return score, exact
end

local function _confirm_dead_marker_candidate(candidate)
    if not candidate or not candidate.unit then
        return false
    end

    local unit = candidate.unit
    local category_key = candidate.category_key or resolve_category_key(unit, get_unit_category_key_only(unit))
    if not is_marker_category(category_key) then
        return false
    end

    local attacker = candidate.attacking_unit or candidate.health_attacker or get_cached_confirmed_attacker(unit) or get_cached_last_damage_attacker(unit)
    local position = _get_candidate_position(candidate) or safe_get_unit_position(unit) or get_cached_position(unit)

    _pending_dead_marker_candidates[unit] = nil
    confirm_local_player_kill(unit, attacker, position)
    cache_confirmed_kill(unit, attacker, category_key, position)
    spawn_x_marker_for_unit(unit, category_key, attacker, position, true)
    return true
end

local function _run_candidate_match_pass()
    local now = _noc_now()
    _prune_local_kill_signals(now)
    _prune_dead_marker_candidates(now)

    if #_pending_local_kill_signals == 0 then
        return
    end

    for i = #_pending_local_kill_signals, 1, -1 do
        local signal = _pending_local_kill_signals[i]
        local best_candidate = nil
        local best_score = nil
        local best_exact = false
        local second_score = nil

        for unit, candidate in pairs(_pending_dead_marker_candidates) do
            local score, exact = _score_signal_candidate(signal, candidate)
            if score ~= nil then
                if best_score == nil or score < best_score then
                    second_score = best_score
                    best_candidate = candidate
                    best_score = score
                    best_exact = exact == true
                elseif second_score == nil or score < second_score then
                    second_score = score
                end
            end
        end

        local should_confirm = false
        if best_candidate then
            if best_exact then
                should_confirm = true
            elseif second_score == nil then
                should_confirm = true
            elseif (second_score - best_score) >= _DEAD_CANDIDATE_SCORE_MARGIN then
                should_confirm = true
            end
        end

        if should_confirm and _confirm_dead_marker_candidate(best_candidate) then
            table.remove(_pending_local_kill_signals, i)
        end
    end
end

_try_match_pending_local_kill_candidates = function()
    if _candidate_match_in_progress then
        return false
    end

    _candidate_match_in_progress = true
    local ok, err = pcall(_run_candidate_match_pass)
    _candidate_match_in_progress = false

    if not ok then
        mod._noc_last_marker_match_error = tostring(err)
        mod._noc_marker_match_fault_count = (mod._noc_marker_match_fault_count or 0) + 1
        _pending_local_kill_signals = {}
        _pending_dead_marker_candidates = {}
        _pending_marker_retries = {}
        return false
    end

    return true
end

local function queue_marker_retry(unit, category_key, attacking_unit, fallback_position)
    if not unit or type(unit) ~= "userdata" then
        return
    end

    local now = _noc_now()
    local entry = _pending_marker_retries[unit]
    if not entry or (entry.expire_t and now >= entry.expire_t) then
        entry = {
            created_t = now,
            attempts = 0,
            expire_t = now + _MARKER_RETRY_WINDOW,
        }
    end

    entry.unit = unit
    entry.category_key = category_key or entry.category_key
    entry.attacking_unit = attacking_unit or entry.attacking_unit
    entry.fallback_position = safe_get_unit_position(unit)
        or _noc_normalize_position(fallback_position)
        or _noc_normalize_position(entry.fallback_position)
        or get_cached_position(unit)
    entry.next_try_t = now + _MARKER_RETRY_INTERVAL
    _pending_marker_retries[unit] = entry

    if _upsert_dead_marker_candidate then
        _upsert_dead_marker_candidate(unit, entry.category_key, attacking_unit, entry.fallback_position, nil, "retry")
    end
end

local function register_dead_marker_candidate(unit, category_key, attacking_unit, fallback_position, optional_unit_id, source, damage_profile_name)
    if not unit or type(unit) ~= "userdata" then
        return
    end

    local resolved_category = resolve_category_key(unit, category_key or get_unit_category_key_only(unit))
    if not is_marker_category(resolved_category) then
        return
    end

    _upsert_dead_marker_candidate(unit, resolved_category, attacking_unit, fallback_position, optional_unit_id, source or "late_death", damage_profile_name)
    _try_match_pending_local_kill_candidates()
end

ensure_local_damage_evidence_from_health = function(unit, hit_world_position)
    if not unit or type(unit) ~= "userdata" then
        return false, nil
    end

    local health_extension = nil
    pcall(function()
        if ScriptUnit and ScriptUnit.has_extension then
            health_extension = ScriptUnit.has_extension(unit, "health_system")
        elseif ScriptUnit and ScriptUnit.extension then
            health_extension = ScriptUnit.extension(unit, "health_system")
        end
    end)

    if not health_extension then
        return false, nil
    end

    local local_attacker = nil

    if health_extension.last_damaging_unit then
        local ok_attacker, attacker = pcall(health_extension.last_damaging_unit, health_extension)
        if ok_attacker and attacker and is_local_player_unit and is_local_player_unit(attacker) then
            local_attacker = attacker
        end
    end

    if local_attacker then
        record_local_player_damage(unit, local_attacker, hit_world_position)
        return true, local_attacker
    end

    if health_extension.damaging_players then
        local ok_players, damaging_players = pcall(health_extension.damaging_players, health_extension)
        local local_player = get_local_player()

        if ok_players and damaging_players and local_player then
            for i = 1, #damaging_players do
                if damaging_players[i] == local_player then
                    record_local_player_damage(unit, nil, hit_world_position)
                    return true, nil
                end
            end
        end
    end

    return false, nil
end

local function try_bind_local_kill_signal_to_unit(unit, attacking_unit, hit_world_position, optional_unit_id)
    if not unit or type(unit) ~= "userdata" then
        return false
    end

    if attacking_unit and is_local_player_unit and is_local_player_unit(attacking_unit) then
        confirm_local_player_kill(unit, attacking_unit, hit_world_position)
        return true
    end

    if is_explicit_other_player_attacker(attacking_unit) then
        return false
    end

    local unit_id = optional_unit_id or get_unit_network_id(unit)
    local fallback_attacker = attacking_unit or get_cached_confirmed_attacker(unit) or get_cached_last_damage_attacker(unit)
    local health_evidence, health_attacker = ensure_local_damage_evidence_from_health(unit, hit_world_position)

    if not fallback_attacker and health_attacker then
        fallback_attacker = health_attacker
    end

    if health_attacker and is_local_player_unit and is_local_player_unit(health_attacker) then
        confirm_local_player_kill(unit, health_attacker, hit_world_position)
        return true
    end

    if unit_id and consume_exact_local_kill_signal(unit_id) then
        if fallback_attacker or health_evidence or local_player_hit_unit_recently(unit) then
            confirm_local_player_kill(unit, fallback_attacker, hit_world_position)
            return true
        end

        confirm_local_player_kill(unit, fallback_attacker, hit_world_position)
        return true
    end

    local has_local_damage_evidence = local_player_hit_unit_recently(unit) or health_evidence
    if has_local_damage_evidence and consume_local_kill_signal(unit, hit_world_position) then
        confirm_local_player_kill(unit, fallback_attacker, hit_world_position)
        return true
    end

    local INSTANT_KILL_WINDOW = 0.5
    local recent_rec, recent_age = get_recent_local_damage_entry(unit, INSTANT_KILL_WINDOW)
    if recent_rec then
        local health_confirmed, health_atk = ensure_local_damage_evidence_from_health(unit, hit_world_position)
        if health_confirmed and health_atk and is_local_player_unit and is_local_player_unit(health_atk) then
            confirm_local_player_kill(unit, health_atk, hit_world_position or recent_rec.position)
            return true
        end
    end

    return false
end

cache_confirmed_kill = function(unit, attacking_unit, category_key, fallback_position)
    if not unit or type(unit) ~= "userdata" then
        return nil
    end

    local info = _unit_info_cache[unit]
    if not info then
        info = {}
        _unit_info_cache[unit] = info
    end

    info.last_update_t = _noc_now()

    if category_key and category_key ~= "unknown" then
        info.category_key = category_key
    end

    local health_attacker, health_hit_pos = get_health_kill_context(unit)
    local confirmed_attacker = attacking_unit or health_attacker or info.confirmed_attacker
    local confirmed_is_local = nil

    if confirmed_attacker then
        confirmed_is_local = (is_local_player_unit ~= nil and is_local_player_unit(confirmed_attacker) == true)
    elseif info.is_local_kill ~= nil then

        confirmed_is_local = info.is_local_kill == true
    end

    if confirmed_attacker then
        info.attacker = confirmed_attacker
        info.confirmed_attacker = confirmed_attacker
        info.last_damage_attacker = confirmed_attacker
        mod._noc_last_attacker_cache[unit] = confirmed_attacker
    end

    if confirmed_is_local ~= nil then
        info.last_damage_is_local = confirmed_is_local
        info.is_local_kill = confirmed_is_local
    elseif info.is_local_kill == nil then
        info.is_local_kill = false
    end

    local pos = safe_get_unit_position(unit)
        or _noc_normalize_position(fallback_position)
        or _noc_normalize_position(health_hit_pos)
    if pos then
        info.position = pos
    end

    return info
end

local X_MARKER_DURATION_SETTING_ID = "x_marker_duration"
local X_MARKER_SCALE_SETTING_ID = "x_marker_scale"
local X_MARKER_ALPHA_SETTING_ID = "x_marker_alpha"
local X_MARKER_HEIGHT_SETTING_ID = "x_marker_height"

local function _noc_refresh_marker_runtime_settings()
    local cache = mod._noc_marker_runtime or {}
    mod._noc_marker_runtime = cache

    if not mod.get then
        return cache
    end

    -- Cache frequently read settings so templates and update loops avoid repeated mod:get calls.
    cache.enabled = mod:get(ENABLED_SETTING_ID) == true
    cache.x_marker_enabled = mod:get("x_marker_color_by_category") == true
    cache.x_marker_only_self_kills = mod:get("x_marker_only_self_kills") == true
    cache.x_marker_duration = mod:get("x_marker_duration")
    cache.x_marker_scale = mod:get("x_marker_scale")
    cache.x_marker_alpha = mod:get("x_marker_alpha")
    cache.x_marker_height = mod:get("x_marker_height")
    cache.x_marker_outline_thickness = mod:get("x_marker_outline_thickness")
    cache.x_marker_outline_color = mod:get("x_marker_outline_color") or "black"

    return cache
end

mod._noc_refresh_marker_runtime_settings = _noc_refresh_marker_runtime_settings
_noc_refresh_marker_runtime_settings()

function mod:noc_get_x_marker_value(setting_id, default_value)
    local cache = mod._noc_marker_runtime
    local v = cache and cache[setting_id]
    if type(v) == "number" then
        return v
    end

    v = mod.get and mod:get(setting_id)
    if type(v) == "number" then
        return v
    end

    return default_value
end

local function _round_to_int(v)
    if type(v) ~= "number" then
        return nil
    end
    if v >= 0 then
        return math_floor(v + 0.5)
    end
    return -math_floor((-v) + 0.5)
end

local function _normalize_alpha_setting(v)
    if v == nil then
        return nil
    end
    if type(v) ~= "number" then
        return nil
    end
    if v <= 1 then
        return math_clamp(v, 0, 1)
    end
    if v <= 10 then
        return math_clamp(v / 10, 0, 1)
    end
    return math_clamp(v, 0, 1)
end

local X_MARKER_ONLY_SELF_KILLS_SETTING_ID = "x_marker_only_self_kills"
local X_MARKER_ENABLED_SETTING_ID = "x_marker_color_by_category"
local X_MARKER_ELITE_COLOR_SETTING_ID = "x_marker_elite_color"
local X_MARKER_SPECIALIST_COLOR_SETTING_ID = "x_marker_specialist_color"
local X_MARKER_ICON_SHAPE_SETTING_ID = "x_marker_icon_shape"

local O_MARKER_TYPE = "nocorpses_kill_o"
local X_MARKER_TYPE = "nocorpses_kill_x"

local kill_x_markers = {}
mod.kill_x_markers = kill_x_markers
mod._noc_pending_marker_spawn_contexts = mod._noc_pending_marker_spawn_contexts or {}

_recent_marked_units = {}
local _DEDUP_WINDOW = 0.5

mod._noc_last_attacker_cache = mod._noc_last_attacker_cache or {}

_pending_local_kill_signals = _pending_local_kill_signals or {}
_SIGNAL_WINDOW = _SIGNAL_WINDOW or 4.0
_SIGNAL_MATCH_RADIUS = _SIGNAL_MATCH_RADIUS or 5.0
_SIGNAL_FALLBACK_WINDOW = _SIGNAL_FALLBACK_WINDOW or 0.35

_local_player_damage_record = _local_player_damage_record or {}
_DAMAGE_RECORD_WINDOW = _DAMAGE_RECORD_WINDOW or 20.0

local function _clone_position(pos)
    return _noc_normalize_position(pos)
end

_distance_squared = function(a, b)
    local ax, ay, az = _noc_position_components(a)
    local bx, by, bz = _noc_position_components(b)
    if ax == nil or bx == nil then
        return nil
    end

    local dx = ax - bx
    local dy = ay - by
    local dz = az - bz

    return dx * dx + dy * dy + dz * dz
end

local function _get_unit_match_position(unit, fallback_position)
    local position = safe_get_unit_position(unit) or _noc_normalize_position(fallback_position)

    if not position then
        local info = unit and _unit_info_cache[unit]
        position = info and _noc_normalize_position(info.position) or nil
    end

    if not position then
        local rec = unit and _local_player_damage_record[unit]
        position = rec and _noc_normalize_position(rec.position) or nil
    end

    if not position then
        local rec = unit and _local_player_warpfire_contact_record[unit]
        position = rec and _noc_normalize_position(rec.position) or nil
    end

    return position
end

local_player_hit_unit_recently = function(unit)
    if not unit then return false end
    local rec = _local_player_damage_record[unit]
    if not rec then return false end
    return (_noc_now() - rec.t) <= _DAMAGE_RECORD_WINDOW
end

local_player_warpfire_contact_recently = function(unit)
    if not unit then
        return false
    end

    local rec = _local_player_warpfire_contact_record[unit]
    if not rec then
        return false
    end

    return (_noc_now() - rec.t) <= _WARPFIRE_CONTACT_WINDOW
end

local function _is_unique_recent_warpfire_candidate(target_unit)
    local now = _noc_now()
    local count = 0

    for unit, rec in pairs(_local_player_warpfire_contact_record) do
        if unit == target_unit or ((now - (rec.t or 0)) <= _WARPFIRE_CONTACT_WINDOW and not get_cached_is_local_kill(unit)) then
            local category_key = resolve_category_key(unit, get_unit_category_key_only(unit))
            if is_marker_category(category_key) then
                count = count + 1
                if unit ~= target_unit and count > 1 then
                    return false
                end
            end
        end
    end

    return count == 1
end

_prune_local_kill_signals = function(now)
    for i = #_pending_local_kill_signals, 1, -1 do
        local entry = _pending_local_kill_signals[i]
        if (now - entry.t) > _SIGNAL_WINDOW then
            table.remove(_pending_local_kill_signals, i)
        end
    end
end

consume_exact_local_kill_signal = function(unit_id)
    if not unit_id then
        return false
    end

    local now = _noc_now()
    _prune_local_kill_signals(now)

    for i = #_pending_local_kill_signals, 1, -1 do
        local entry = _pending_local_kill_signals[i]
        if entry and entry.unit_id and entry.unit_id == unit_id then
            table.remove(_pending_local_kill_signals, i)
            return true
        end
    end

    return false
end

consume_local_kill_signal = function(unit, fallback_position)
    local now = _noc_now()
    _prune_local_kill_signals(now)

    local match_position = _get_unit_match_position(unit, fallback_position)
    local max_distance_sq = _SIGNAL_MATCH_RADIUS * _SIGNAL_MATCH_RADIUS
    local warpfire_rec = nil
    local warpfire_position = nil
    local warpfire_radius_sq = _WARPFIRE_SIGNAL_RADIUS * _WARPFIRE_SIGNAL_RADIUS
    local best_index = nil
    local best_score = nil

    local has_warpfire_evidence = local_player_warpfire_contact_recently(unit)
    if has_warpfire_evidence then
        warpfire_rec = get_recent_local_warpfire_contact_entry(unit, _WARPFIRE_CONTACT_WINDOW)
        warpfire_position = warpfire_rec and warpfire_rec.position or nil
    end

    for i = #_pending_local_kill_signals, 1, -1 do
        local entry = _pending_local_kill_signals[i]
        local age = now - entry.t
        local matched = false
        local score = age
        local signal_position = entry.position

        if match_position and signal_position then
            local dist_sq = _distance_squared(match_position, signal_position)
            if dist_sq ~= nil and dist_sq <= max_distance_sq then
                matched = true
                score = score + dist_sq * 0.01
            end
        end

        if not matched and has_warpfire_evidence and signal_position and warpfire_position then
            local dist_sq = _distance_squared(warpfire_position, signal_position)
            if dist_sq ~= nil and dist_sq <= warpfire_radius_sq then
                matched = true
                score = score + dist_sq * 0.01 + 0.25
            end
        end

        if matched and (best_score == nil or score < best_score) then
            best_index = i
            best_score = score
        end
    end

    if not best_index then
        return false
    end

    table.remove(_pending_local_kill_signals, best_index)
    return true
end

cleanup_pending_local_kills = function()
    local now = _noc_now()

    for i = #_pending_local_kill_signals, 1, -1 do
        local entry = _pending_local_kill_signals[i]
        if (now - entry.t) > _SIGNAL_WINDOW then
            table.remove(_pending_local_kill_signals, i)
        end
    end

    for u, rec in pairs(_local_player_damage_record) do
        if (now - rec.t) > _DAMAGE_RECORD_WINDOW then
            _local_player_damage_record[u] = nil
        end
    end

    for u, rec in pairs(_local_player_warpfire_contact_record) do
        if (now - rec.t) > _WARPFIRE_CONTACT_WINDOW then
            _local_player_warpfire_contact_record[u] = nil
        end
    end
end

mod:hook_require("scripts/ui/hud/elements/world_markers/hud_element_world_markers", function(HudElementWorldMarkers)

    if rawget(HudElementWorldMarkers, "__noc_apply_scale_hooked") ~= true then
        rawset(HudElementWorldMarkers, "__noc_apply_scale_hooked", true)

        local function _noc_numeric_world_marker_scale(widget, scale)
            local value = scale
            if type(value) ~= "number" or value <= 0 then
                value = widget and widget.scale
            end
            if type(value) ~= "number" or value <= 0 then
                value = 1
            end
            return math_clamp(value, 0.05, 20)
        end

        local function _noc_apply_inverse_draw_lock(widget, scale)
            if not widget then
                return
            end

            -- Important: do NOT overwrite widget.scale and do NOT shrink content.size.
            -- Darktide uses those root values to compute the world -> screen anchor.
            -- v26 forced widget.scale=1; that fixed size but moved the anchor upward.
            -- Here the engine is allowed to keep its anchor scale, while every visual
            -- pass is drawn with the inverse scale so the final on-screen icon remains
            -- fixed and small at long range.
            local content = widget.content
            if not content then
                return
            end

            local engine_scale = _noc_numeric_world_marker_scale(widget, scale)
            content._noc_force_draw_lock = true
            content._noc_last_world_marker_scale = engine_scale
            content._noc_locked_root_w = nil
            content._noc_locked_root_h = nil

            local inv = 1 / engine_scale
            local locked_w = content._noc_locked_w
            local locked_h = content._noc_locked_h
            local locked_font_size = content._noc_locked_font_size
            local locked_outline_offset = content._noc_locked_outline_offset or 0

            local style = widget.style
            if style then
                for _, style_data in pairs(style) do
                    if type(style_data) == "table" then
                        if locked_font_size and style_data._noc_lock_text_size then
                            style_data.font_size = locked_font_size * inv
                        end

                        if locked_w and locked_h and (style_data._noc_lock_text_size or style_data._noc_lock_texture_size) and style_data.size then
                            style_data.size[1] = locked_w * inv
                            style_data.size[2] = locked_h * inv
                        end

                        if style_data.offset and (style_data._noc_lock_text_size or style_data._noc_lock_texture_size) then
                            style_data.offset[1] = (style_data._noc_outline_dir_x or 0) * locked_outline_offset * inv
                            style_data.offset[2] = (style_data._noc_outline_dir_y or 0) * locked_outline_offset * inv
                        end

                        style_data.scale = nil
                        style_data.size_addition = nil
                    end
                end
            end
        end

        mod:hook(HudElementWorldMarkers, "_apply_scale", function(func, self, widget, scale)
            if widget and widget.content and widget.content._noc_force_draw_lock then
                local result = func(self, widget, scale)
                _noc_apply_inverse_draw_lock(widget, scale)
                return result
            end

            return func(self, widget, scale)
        end)
    end

    if rawget(HudElementWorldMarkers, "__noc_init_hooked") == true then
        return
    end
    rawset(HudElementWorldMarkers, "__noc_init_hooked", true)

    mod:hook(HudElementWorldMarkers, "init", function(func, self, parent, draw_layer, start_scale)
        func(self, parent, draw_layer, start_scale)

        local function _load_template(relpath)
            local ok, t = pcall(function()
                return mod:io_dofile(relpath)
            end)
            if ok and t then
                return t
            end
            return nil
        end

        local template_x = _load_template("NoCorpses/scripts/mods/NoCorpses/world_marker_template_nocorpses_kill_x")
        local template_o = _load_template("NoCorpses/scripts/mods/NoCorpses/world_marker_template_nocorpses_kill_o")

        if not template_x and not template_o then
            return
        end

        local templates = self._marker_templates
        if not templates then
            return
        end

        local function _register(tmpl, fallback_name)
            if not tmpl then
                return
            end
            local name = tmpl.name or fallback_name
            tmpl.name = name
            templates[name] = tmpl
        end

        _register(template_x, X_MARKER_TYPE)
        _register(template_o, O_MARKER_TYPE)
    end)
end)

function mod:cb_on_kill_x_marker_spawned(marker_id)
    if not marker_id then
        return
    end

    local now = mod._noc_kill_marker_time or 0
    local pending_contexts = mod._noc_pending_marker_spawn_contexts or {}
    local ctx = table.remove(pending_contexts, 1)
    kill_x_markers[#kill_x_markers + 1] = {
        id = marker_id,
        spawn_t = now,
        duration = ctx and ctx.duration or 1.5,
        category_key = ctx and ctx.category_key or nil,
    }
end

local function get_color_from_setting(setting_id, default_color_name)
    local color_name = mod:get(setting_id) or default_color_name
    if color_name and Color and Color[color_name] then
        local ok, value = pcall(Color[color_name], 255, true)
        if ok and value then
            return value
        end
    end

    if default_color_name and Color and Color[default_color_name] then
        local ok, value = pcall(Color[default_color_name], 255, true)
        if ok and value then
            return value
        end
    end

    return nil
end

spawn_x_marker_for_unit = function(unit, category_key, attacking_unit, fallback_position, no_retry)

    category_key = resolve_category_key(unit, category_key)

    if not is_marker_category_enabled(category_key) then
        if not no_retry and category_key == "unknown" and unit and (local_player_hit_unit_recently(unit) or get_cached_is_local_kill(unit)) then
            queue_marker_retry(unit, category_key, attacking_unit, fallback_position)
        end
        return
    end

    if (mod._noc_marker_runtime and mod._noc_marker_runtime.x_marker_only_self_kills) == true then
        local confirmed_local_kill = false

        if attacking_unit and is_local_player_unit and is_local_player_unit(attacking_unit) then
            confirmed_local_kill = true
        end

        if not confirmed_local_kill then
            confirmed_local_kill = get_cached_is_local_kill(unit)
        end

        if not confirmed_local_kill then
            local confirmed_attacker = get_cached_confirmed_attacker(unit)
            if confirmed_attacker and is_local_player_unit and is_local_player_unit(confirmed_attacker) then
                confirmed_local_kill = true
            end
        end

        if not confirmed_local_kill then
            confirmed_local_kill = try_bind_local_kill_signal_to_unit(unit, attacking_unit, fallback_position)
        end

        if not confirmed_local_kill then
            if not no_retry then
                queue_marker_retry(unit, category_key, attacking_unit, fallback_position)
            end
            return
        end
    end

    if not attacking_unit then
        attacking_unit = get_cached_confirmed_attacker(unit) or get_cached_last_damage_attacker(unit) or get_cached_attacker(unit)
    end

    if unit then
        local now = mod._noc_kill_marker_time or 0
        local last_marked = _recent_marked_units[unit]
        if last_marked and (now - last_marked) < _DEDUP_WINDOW then
            return
        end

    end

    local duration = mod:noc_get_x_marker_value(X_MARKER_DURATION_SETTING_ID, 1.5) or 1.5
    local scale = mod:noc_get_x_marker_value(X_MARKER_SCALE_SETTING_ID, 1) or 1
    local alpha_raw = mod:noc_get_x_marker_value(X_MARKER_ALPHA_SETTING_ID)
    local alpha = _normalize_alpha_setting(alpha_raw) or 0.9
    local height = mod:noc_get_x_marker_value(X_MARKER_HEIGHT_SETTING_ID, 0.5) or 0.5

    if duration <= 0 or scale <= 0 or alpha <= 0 then
        return
    end

    local position = nil
    if unit then
        position = safe_get_unit_position(unit)
    end

    if not position and fallback_position then
        position = _noc_normalize_position(fallback_position)
    end

    if not position then
        position = get_cached_position(unit)
    end

    if not position then

        if not no_retry then
            queue_marker_retry(unit, category_key, attacking_unit, fallback_position)
        end
        return
    end

    if height ~= 0 then
        local ok_height, elevated_position = pcall(function()
            return position + Vector3(0, 0, height)
        end)
        if ok_height then
            position = _noc_normalize_position(elevated_position) or position
        end
    end

    local event_manager = Managers and Managers.event
    if not event_manager then
        return
    end

    local cb = callback(mod, "cb_on_kill_x_marker_spawned")

    local marker_color = nil
    if category_key == "elite" then
        marker_color = get_color_from_setting(X_MARKER_ELITE_COLOR_SETTING_ID, "red")
    elseif category_key == "specialist" then
        marker_color = get_color_from_setting(X_MARKER_SPECIALIST_COLOR_SETTING_ID, "blue")
    end

    local icon_shape = mod:get(X_MARKER_ICON_SHAPE_SETTING_ID) == "o" and "o" or "x"
    local marker_type = icon_shape == "o" and O_MARKER_TYPE or X_MARKER_TYPE

    local noc_spawn_distance = nil
    local ok_distance = pcall(function()
        local local_player = get_local_player()
        local local_player_unit = local_player and local_player.player_unit
        local player_position = safe_get_unit_position(local_player_unit)
        if player_position and position then
            local dist_sq = _distance_squared(position, player_position)
            if dist_sq then
                noc_spawn_distance = math.sqrt(dist_sq)
            end
        end
    end)
    if not ok_distance then
        noc_spawn_distance = nil
    end

    local data = {
        noc_fixed_screen_marker = true,
        noc_world_position = _clone_position(position),
        distance = noc_spawn_distance,
        nocorpses_kill_x = (icon_shape == "x"),
        nocorpses_kill_o = (icon_shape == "o"),
        alpha = alpha,
        scale = scale,
        color = marker_color,
    }

    local pending_contexts = mod._noc_pending_marker_spawn_contexts or {}
    pending_contexts[#pending_contexts + 1] = {
        duration = duration,
        category_key = category_key,
    }
    mod._noc_pending_marker_spawn_contexts = pending_contexts

    local ok_marker = pcall(function()
        event_manager:trigger("add_world_marker_position", marker_type, position, cb, data)
    end)

    if not ok_marker then
        table.remove(pending_contexts, #pending_contexts)
        return
    end

    if unit then
        _recent_marked_units[unit] = mod._noc_kill_marker_time or 0
        _pending_marker_retries[unit] = nil
    end
end

is_local_player_unit = function(unit)
    if not unit then
        return false
    end

    local ok_spawn, result_spawn = pcall(function()
        local player_unit_spawn_manager = Managers
            and Managers.state
            and Managers.state.player_unit_spawn
        if not player_unit_spawn_manager then
            return nil
        end

        local attacking_player = player_unit_spawn_manager:owner(unit)
        if not attacking_player then
            return nil
        end

        local is_local = not attacking_player.remote
            and attacking_player:is_human_controlled()
        return is_local
    end)

    if ok_spawn and result_spawn == true then
        return true
    end

    local ok_direct, result_direct = pcall(function()
        local local_player = get_local_player()
        if not local_player then
            return false
        end

        return unit == local_player.player_unit
    end)

    if ok_direct and result_direct == true then
        return true
    end

    return false
end

mod.ragdoll_removal_queue = mod.ragdoll_removal_queue or {}

mod:hook_require("scripts/extension_systems/health/health_extension", function(HealthExtension)
    if type(HealthExtension) ~= "table" then
        return
    end

    if type(HealthExtension.set_last_damaging_unit) == "function"
        and rawget(HealthExtension, "__noc_set_last_damaging_unit_hooked") ~= true then
        rawset(HealthExtension, "__noc_set_last_damaging_unit_hooked", true)
        mod:hook_safe(HealthExtension, "set_last_damaging_unit", function(self, last_damaging_unit, hit_zone_name, last_hit_was_critical, hit_world_position_or_nil)
            local unit = self and self._unit
            if not unit or type(unit) ~= "userdata" then
                return
            end

            pcall(precache_unit_info, unit, last_damaging_unit, hit_world_position_or_nil)

            if last_damaging_unit and is_local_player_unit and is_local_player_unit(last_damaging_unit) then

                record_local_player_damage(unit, last_damaging_unit, hit_world_position_or_nil)
            end
        end)
    end

    if type(HealthExtension.add_damage) == "function"
        and rawget(HealthExtension, "__noc_add_damage_hooked") ~= true then
        rawset(HealthExtension, "__noc_add_damage_hooked", true)
        mod:hook_safe(HealthExtension, "add_damage", function(self, damage_amount, permanent_damage, hit_actor, damage_profile, attack_type, attack_direction, attacking_unit)
            local unit = self and self._unit
            if not unit or type(unit) ~= "userdata" then
                return
            end

            if type(damage_amount) == "number" and damage_amount > 0 then
                pcall(precache_unit_info, unit, attacking_unit, nil)

                if attacking_unit and is_local_player_unit and is_local_player_unit(attacking_unit) then
                    record_local_player_damage(unit, attacking_unit, nil)
                end
            end
        end)
    end

    if type(HealthExtension.kill) ~= "function"
        or rawget(HealthExtension, "__noc_kill_hooked") == true then
        return
    end

    rawset(HealthExtension, "__noc_kill_hooked", true)

    mod:hook(HealthExtension, "kill", function(func, self)
        local unit = self and self._unit
        local category_key = nil
        local health_attacker = nil
        local fallback_position = nil
        local instant_hide_category = nil
        local should_instant_hide = false

        if unit and type(unit) == "userdata" then
            instant_hide_category, should_instant_hide = get_instant_hide_context(unit)
            health_attacker, fallback_position = get_health_kill_context(unit)
            fallback_position = safe_get_unit_position(unit) or fallback_position or get_cached_position(unit)

            category_key = resolve_category_key(unit, get_unit_category_key_only(unit))
            precache_unit_info(unit, health_attacker, fallback_position)
            cache_confirmed_kill(unit, health_attacker, category_key, fallback_position)
        end

        local result = func(self)

        if unit and type(unit) == "userdata" then
            keep_dead_unit_hidden(unit, instant_hide_category, should_instant_hide, nil)
            spawn_x_marker_for_unit(unit, category_key, health_attacker, fallback_position)
        end

        return result
    end)
end)

mod:hook_require("scripts/extension_systems/health/husk_health_extension", function(HuskHealthExtension)
    if type(HuskHealthExtension) ~= "table" then
        return
    end

    if rawget(HuskHealthExtension, "__noc_husk_hooked") == true then
        return
    end
    rawset(HuskHealthExtension, "__noc_husk_hooked", true)

    if type(HuskHealthExtension.init) == "function" then
        mod:hook_safe(HuskHealthExtension, "init", function(self, extension_init_context, unit, ...)
            if unit and type(unit) == "userdata" then
                self._noc_unit = unit
            end
        end)
    end

    if type(HuskHealthExtension.set_last_damaging_unit) == "function" then
        mod:hook_safe(HuskHealthExtension, "set_last_damaging_unit", function(self, last_damaging_unit, hit_zone_name, last_hit_was_critical)
            local unit = self._noc_unit
            if not unit or type(unit) ~= "userdata" then
                return
            end

            pcall(precache_unit_info, unit, last_damaging_unit, nil)

            if last_damaging_unit and is_local_player_unit and is_local_player_unit(last_damaging_unit) then
                record_local_player_damage(unit, last_damaging_unit, nil)
            end
        end)
    end
end)

mod:hook_require("scripts/utilities/attack/damage", function(Damage)
    if type(Damage) ~= "table" or type(Damage.deal_damage) ~= "function" then
        return
    end

    if rawget(Damage, "__noc_damage_hooked") == true then
        return
    end
    rawset(Damage, "__noc_damage_hooked", true)

    mod:hook_safe(Damage, "deal_damage", function(unit, breed_or_nil, attacking_unit, attacking_unit_owner_unit, attack_result, attack_type, damage_profile, damage_amount, ...)

        if not unit or type(unit) ~= "userdata" then
            return
        end
        if not attacking_unit_owner_unit then
            return
        end
        if not is_local_player_unit or not is_local_player_unit(attacking_unit_owner_unit) then
            return
        end

        pcall(function()
            record_local_player_damage(unit, attacking_unit_owner_unit, nil)
            precache_unit_info(unit, attacking_unit_owner_unit, nil)
        end)

        pcall(function()
            local AttackSettings = require("scripts/settings/damage/attack_settings")
            local attack_results = AttackSettings and AttackSettings.attack_results
            if attack_results and attack_result == attack_results.died then
                confirm_local_player_kill(unit, attacking_unit_owner_unit, nil)
            end
        end)
    end)
end)

local _noc_attack_settings_cache = false
local _noc_damage_settings_cache = false

local function _noc_get_attack_settings()
    if _noc_attack_settings_cache == false then
        local ok, settings = pcall(require, "scripts/settings/damage/attack_settings")
        _noc_attack_settings_cache = ok and settings or nil
    end

    return _noc_attack_settings_cache
end

local function _noc_get_damage_settings()
    if _noc_damage_settings_cache == false then
        local ok, settings = pcall(require, "scripts/settings/damage/damage_settings")
        _noc_damage_settings_cache = ok and settings or nil
    end

    return _noc_damage_settings_cache
end

local function _noc_extract_attack_execute_args(...)
    local extracted = {}
    local num_args = select("#", ...)

    for i = 1, num_args, 2 do
        local key = select(i, ...)
        if type(key) == "string" then
            extracted[key] = select(i + 1, ...)
        end
    end

    local attacking_unit = extracted.attacking_unit_owner_unit or extracted.attacking_unit
    local hit_world_position = extracted.hit_world_position
    local damage_type = extracted.damage_type

    return attacking_unit, hit_world_position, damage_type
end

local function _noc_is_damage_type(damage_type, type_name)
    if damage_type == nil or type_name == nil then
        return false
    end

    if type(damage_type) == "string" then
        return damage_type == type_name
    end

    local damage_settings = _noc_get_damage_settings()
    local damage_types = damage_settings and damage_settings.damage_types
    local enum_value = damage_types and damage_types[type_name] or nil

    return enum_value ~= nil and damage_type == enum_value
end

local function _noc_is_warpfire_damage_type(damage_type)

    return _noc_is_damage_type(damage_type, "burning")
        or _noc_is_damage_type(damage_type, "warpfire")
        or _noc_is_damage_type(damage_type, "warp")
end

local function _noc_is_smite_damage_type(damage_type)
    return _noc_is_damage_type(damage_type, "smite")
end

local function _noc_is_died_attack_result(attack_result)
    if attack_result == nil then
        return false
    end

    if attack_result == "died" then
        return true
    end

    local attack_settings = _noc_get_attack_settings()
    local attack_results = attack_settings and attack_settings.attack_results

    return attack_results ~= nil and attack_result == attack_results.died
end

mod:hook_require("scripts/utilities/attack/attack", function(Attack)
    if type(Attack) ~= "table" or type(Attack.execute) ~= "function" then
        return
    end

    if rawget(Attack, "__noc_attack_execute_v6_hooked") == true then
        return
    end
    rawset(Attack, "__noc_attack_execute_v6_hooked", true)

    mod:hook(Attack, "execute", function(func, attacked_unit, damage_profile, ...)
        local attacking_unit, hit_world_position, damage_type = _noc_extract_attack_execute_args(...)
        local damage_profile_name = _noc_damage_profile_name_from_profile(damage_profile)
        local is_local_attack = attacked_unit
            and type(attacked_unit) == "userdata"
            and attacking_unit
            and is_local_player_unit
            and is_local_player_unit(attacking_unit)

        local category_key = nil
        local track_marker_target = false
        local local_warpfire = false
        local local_smite = false

        if is_local_attack then
            category_key = resolve_category_key(attacked_unit, get_unit_category_key_only(attacked_unit))
            track_marker_target = is_marker_category(category_key)
            local_warpfire = _noc_is_warpfire_damage_type(damage_type)
            local_smite = _noc_is_smite_damage_type(damage_type)

            if track_marker_target or local_warpfire or local_smite then
                local position = hit_world_position or safe_get_unit_position(attacked_unit) or get_cached_position(attacked_unit)
                record_local_player_damage(attacked_unit, attacking_unit, position)

                if local_warpfire then
                    record_local_player_warpfire_contact(attacked_unit, attacking_unit, position, "attack_execute_warpfire_pre")
                end
            end
        end

        local damage_dealt, attack_result, damage_efficiency, stagger_result, hit_weakspot = func(attacked_unit, damage_profile, ...)

        if is_local_attack and _noc_is_died_attack_result(attack_result) then
            local position = hit_world_position or safe_get_unit_position(attacked_unit) or get_cached_position(attacked_unit)
            local final_category_key = resolve_category_key(attacked_unit, category_key or get_unit_category_key_only(attacked_unit))

            register_dead_marker_candidate(attacked_unit, final_category_key, attacking_unit, position, nil, "attack_execute_died", damage_profile_name)
            confirm_local_player_kill(attacked_unit, attacking_unit, position)
            cache_confirmed_kill(attacked_unit, attacking_unit, final_category_key, position)

            if is_marker_category(final_category_key) then
                spawn_x_marker_for_unit(attacked_unit, final_category_key, attacking_unit, position)
            end
        end

        return damage_dealt, attack_result, damage_efficiency, stagger_result, hit_weakspot
    end)
end)

local _noc_record_local_warpfire_buff_owner
local _noc_buff_instance_owner_unit
local function _noc_extract_owner_unit_from_varargs(...)
    local num_args = select("#", ...)

    for i = 1, num_args, 2 do
        if select(i, ...) == "owner_unit" then
            return select(i + 1, ...)
        end
    end

    return nil
end

local function _noc_record_warpfire_from_buff_instance(target_unit, buff_instance, fallback_position, source)
    if not buff_instance then
        return false
    end

    local template = nil
    pcall(function()
        template = buff_instance:template()
    end)

    if not template or template.name ~= "warp_fire" then
        return false
    end

    local owner_unit = _noc_buff_instance_owner_unit and _noc_buff_instance_owner_unit(buff_instance) or nil
    return _noc_record_local_warpfire_buff_owner(target_unit, owner_unit, fallback_position, source)
end

_noc_record_local_warpfire_buff_owner = function(target_unit, owner_unit, fallback_position, source)
    if not target_unit or type(target_unit) ~= "userdata" then
        return false
    end

    if not owner_unit or not is_local_player_unit or not is_local_player_unit(owner_unit) then
        return false
    end

    local position = _noc_normalize_position(fallback_position)
        or safe_get_unit_position(target_unit)
        or get_cached_position(target_unit)

    record_local_player_warpfire_contact(target_unit, owner_unit, position, source)
    record_local_player_damage(target_unit, owner_unit, position)
    return true
end

_noc_buff_instance_owner_unit = function(buff_instance)
    if not buff_instance or not buff_instance.owner_unit then
        return nil
    end

    local ok, owner_unit = pcall(buff_instance.owner_unit, buff_instance)
    if ok then
        return owner_unit
    end

    return nil
end

local function _noc_record_warpfire_from_rpc_buff(self, buff_template_id, owner_unit_id, source)
    local NetworkLookup = rawget(_G, "NetworkLookup")
    local template_name = NetworkLookup and NetworkLookup.buff_templates and NetworkLookup.buff_templates[buff_template_id]

    if template_name ~= "warp_fire" then
        return false
    end

    local target_unit = self and (self._unit or (self._buff_context and self._buff_context.unit))
    local owner_unit = nil

    pcall(function()
        local unit_spawner = Managers and Managers.state and Managers.state.unit_spawner
        if unit_spawner and owner_unit_id then
            owner_unit = unit_spawner:unit(owner_unit_id)
        end
    end)

    return _noc_record_local_warpfire_buff_owner(target_unit, owner_unit, nil, source)
end

mod:hook_require("scripts/extension_systems/buff/buff_extension_base", function(BuffExtensionBase)
    if type(BuffExtensionBase) ~= "table" then
        return
    end

    if rawget(BuffExtensionBase, "__noc_warpfire_internal_buff_v5_hooked") ~= true then
        rawset(BuffExtensionBase, "__noc_warpfire_internal_buff_v5_hooked", true)

        if type(BuffExtensionBase.add_internally_controlled_buff_with_stacks) == "function" then
            mod:hook_safe(BuffExtensionBase, "add_internally_controlled_buff_with_stacks", function(self, template_name, number_of_stacks, t, ...)

                if template_name ~= "warp_fire" then
                    return
                end

                local target_unit = self and (self._unit or (self._buff_context and self._buff_context.unit))
                local owner_unit = _noc_extract_owner_unit_from_varargs(...)
                _noc_record_local_warpfire_buff_owner(target_unit, owner_unit, nil, "warp_fire_internal_stacks")
            end)
        end

        if type(BuffExtensionBase.refresh_duration_of_stacking_buff) == "function" then
            mod:hook_safe(BuffExtensionBase, "refresh_duration_of_stacking_buff", function(self, buff_name, t)

                if buff_name ~= "warp_fire" then
                    return
                end

                local target_unit = self and (self._unit or (self._buff_context and self._buff_context.unit))
                local buff_instance = self and self._stacking_buffs and self._stacking_buffs[buff_name]
                _noc_record_warpfire_from_buff_instance(target_unit, buff_instance, nil, "warp_fire_internal_refresh")
            end)
        end
    end

    if type(BuffExtensionBase.add_proc_event) == "function" and rawget(BuffExtensionBase, "__noc_add_proc_event_hooked") ~= true then
        rawset(BuffExtensionBase, "__noc_add_proc_event_hooked", true)

        mod:hook_safe(BuffExtensionBase, "add_proc_event", function(self, event, params)
            pcall(function()
                if not event or not params then
                    return
                end

                local BuffSettings = require("scripts/settings/buff/buff_settings")
                local proc_events = BuffSettings and BuffSettings.proc_events
                if not proc_events then
                    return
                end

                local is_on_kill = (event == proc_events.on_kill)
                local is_on_hit = (event == proc_events.on_hit)
                local is_on_direct_flamer_hit = (event == proc_events.on_direct_flamer_hit)
                local is_on_warp_fire_applied = (event == proc_events.on_warp_fire_applied)
                local is_on_minion_death = (event == proc_events.on_minion_death)
                if not is_on_kill and not is_on_hit and not is_on_direct_flamer_hit and not is_on_warp_fire_applied and not is_on_minion_death then
                    return
                end

                local owner_unit = self._unit or self._owner_unit
                if not owner_unit or not is_local_player_unit or not is_local_player_unit(owner_unit) then
                    return
                end

                if is_on_warp_fire_applied then
                    local buffed_unit = params.buffed_unit or params.unit
                    local buffer_unit = params.buffer_unit or owner_unit
                    _noc_record_local_warpfire_buff_owner(buffed_unit, buffer_unit, nil, "warp_fire_proc")
                    return
                end

                local attacked_unit = params.attacked_unit or params.dying_unit
                if not attacked_unit or type(attacked_unit) ~= "userdata" then
                    return
                end

                local tags = params.tags
                local is_elite_or_special = tags and (tags.elite or tags.special or tags.monster)
                if not is_elite_or_special then

                    local cat = get_unit_category_key_only(attacked_unit)
                    if not is_marker_category(cat) then
                        return
                    end
                end

                local pos_box = params.attacked_unit_position or params.hit_world_position or params.position
                local position = _noc_normalize_position(pos_box) or safe_get_unit_position(attacked_unit)

                local attacking_unit = params.attacking_unit or owner_unit
                local category_key = nil

                if tags then
                    if tags.monster then
                        category_key = "boss"
                    elseif tags.special then
                        category_key = "specialist"
                    elseif tags.elite then
                        category_key = "elite"
                    end
                end

                category_key = resolve_category_key(attacked_unit, category_key)

                if is_on_minion_death then

                    local confirmed_local = attacking_unit and is_local_player_unit and is_local_player_unit(attacking_unit)

                    if not confirmed_local then
                        confirmed_local = get_cached_is_local_kill(attacked_unit)
                    end

                    if not confirmed_local then
                        return
                    end

                    record_local_player_damage(attacked_unit, attacking_unit or owner_unit, position)
                    confirm_local_player_kill(attacked_unit, attacking_unit or owner_unit, position)
                    cache_confirmed_kill(attacked_unit, attacking_unit or owner_unit, category_key, position)

                    if is_marker_category(category_key) then
                        spawn_x_marker_for_unit(attacked_unit, category_key, attacking_unit or owner_unit, position)
                    end

                    return
                end

                if is_on_direct_flamer_hit then
                    record_local_player_warpfire_contact(attacked_unit, attacking_unit, position, "direct_flamer_proc")
                    record_local_player_damage(attacked_unit, attacking_unit, position)
                    return
                end

                record_local_player_damage(attacked_unit, attacking_unit, position)

                if is_on_hit then
                    return
                end

                confirm_local_player_kill(attacked_unit, attacking_unit, position)
                cache_confirmed_kill(attacked_unit, attacking_unit, category_key, position)

                if is_marker_category(category_key) then
                    spawn_x_marker_for_unit(attacked_unit, category_key, attacking_unit, position)
                end
            end)
        end)
    end

    if rawget(BuffExtensionBase, "__noc_warpfire_buff_rpc_hooked") ~= true then
        rawset(BuffExtensionBase, "__noc_warpfire_buff_rpc_hooked", true)

        if type(BuffExtensionBase.rpc_add_buff) == "function" then
            mod:hook_safe(BuffExtensionBase, "rpc_add_buff", function(self, channel_id, game_object_id, buff_template_id, server_index, owner_unit_id, optional_lerp_value, optional_item_slot_id, optional_parent_buff_template_id, from_talent)
                pcall(_noc_record_warpfire_from_rpc_buff, self, buff_template_id, owner_unit_id, "warp_fire_rpc")
            end)
        end

        if type(BuffExtensionBase.rpc_add_buff_with_stacks) == "function" then
            mod:hook_safe(BuffExtensionBase, "rpc_add_buff_with_stacks", function(self, channel_id, game_object_id, buff_template_id, server_index_array, owner_unit_id, optional_lerp_value, optional_item_slot_id, optional_parent_buff_template_id)
                pcall(_noc_record_warpfire_from_rpc_buff, self, buff_template_id, owner_unit_id, "warp_fire_rpc")
            end)
        end

        if type(BuffExtensionBase.rpc_buff_set_start_time) == "function" then
            mod:hook_safe(BuffExtensionBase, "rpc_buff_set_start_time", function(self, channel_id, game_object_id, server_index, activation_frame)
                pcall(function()
                    local index = self._buff_index_map and self._buff_index_map[server_index]
                    local buff_instance = index and self._buffs_by_index and self._buffs_by_index[index]
                    local target_unit = self._unit or (self._buff_context and self._buff_context.unit)

                    _noc_record_warpfire_from_buff_instance(target_unit, buff_instance, nil, "warp_fire_refresh")
                end)
            end)
        end
    end
end)

mod:hook_require("scripts/extension_systems/buff/minion_buff_extension", function(MinionBuffExtension)
    if type(MinionBuffExtension) ~= "table" then
        return
    end

    if rawget(MinionBuffExtension, "__noc_warpfire_internal_minion_v5_hooked") == true then
        return
    end
    rawset(MinionBuffExtension, "__noc_warpfire_internal_minion_v5_hooked", true)

    if type(MinionBuffExtension.add_internally_controlled_buff) == "function" then
        mod:hook_safe(MinionBuffExtension, "add_internally_controlled_buff", function(self, template_name, t, ...)

            if template_name ~= "warp_fire" then
                return
            end

            local target_unit = self and (self._unit or (self._buff_context and self._buff_context.unit))
            local owner_unit = _noc_extract_owner_unit_from_varargs(...)
            _noc_record_local_warpfire_buff_owner(target_unit, owner_unit, nil, "warp_fire_internal_add")
        end)
    end
end)

local function _noc_is_local_warpfire_action(self)
    if not self then
        return false
    end

    local player_unit = self._player_unit
    if not player_unit or not is_local_player_unit or not is_local_player_unit(player_unit) then
        return false
    end

    local flamer_gas_template = self._flamer_gas_template
    if not flamer_gas_template then
        return false
    end

    return flamer_gas_template.dot_buff_name == "warp_fire"
end

local function _noc_record_local_warpfire_hit(hit_unit, player_unit, hit_pos)
    if not hit_unit or type(hit_unit) ~= "userdata" then
        return
    end

    if hit_unit == player_unit then
        return
    end

    local category_key = resolve_category_key(hit_unit, get_unit_category_key_only(hit_unit))
    if not is_marker_category(category_key) then
        return
    end

    record_local_player_warpfire_contact(hit_unit, player_unit, hit_pos, "action_raycast")
end

mod:hook_require("scripts/extension_systems/weapon/actions/action_flamer_gas", function(ActionFlamerGas)
    if type(ActionFlamerGas) ~= "table" or type(ActionFlamerGas._process_hit) ~= "function" then
        return
    end

    if rawget(ActionFlamerGas, "__noc_warpfire_process_hit_hooked") == true then
        return
    end
    rawset(ActionFlamerGas, "__noc_warpfire_process_hit_hooked", true)

    if type(ActionFlamerGas._hit_target) == "function" then
        mod:hook_safe(ActionFlamerGas, "_hit_target", function(self, hit_unit, hit_pos)
            pcall(function()
                if not _noc_is_local_warpfire_action(self) then
                    return
                end

                record_local_player_warpfire_contact(hit_unit, self._player_unit, hit_pos, "action_server_hit_target")
                record_local_player_damage(hit_unit, self._player_unit, hit_pos)
            end)
        end)
    end

    mod:hook_safe(ActionFlamerGas, "_process_hit", function(self, hit, player_unit, player_pos, side_system, t, hit_units_this_frame, is_server)
        pcall(function()
            if not _noc_is_local_warpfire_action(self) then
                return
            end

            local hit_actor = hit and hit[4]
            local hit_pos = hit and hit[1]
            if not hit_actor then
                return
            end

            local hit_unit = Actor.unit(hit_actor)
            _noc_record_local_warpfire_hit(hit_unit, player_unit, hit_pos)
        end)
    end)
end)

mod:hook_require("scripts/extension_systems/weapon/actions/action_flamer_gas_burst", function(ActionFlamerGasBurst)
    if type(ActionFlamerGasBurst) ~= "table" or type(ActionFlamerGasBurst._process_hit) ~= "function" then
        return
    end

    if rawget(ActionFlamerGasBurst, "__noc_warpfire_process_hit_hooked") == true then
        return
    end
    rawset(ActionFlamerGasBurst, "__noc_warpfire_process_hit_hooked", true)

    if type(ActionFlamerGasBurst._burn_target) == "function" then
        mod:hook_safe(ActionFlamerGasBurst, "_burn_target", function(self, t, target_unit)
            pcall(function()
                if not _noc_is_local_warpfire_action(self) then
                    return
                end

                local position = safe_get_unit_position(target_unit) or get_cached_position(target_unit)
                record_local_player_warpfire_contact(target_unit, self._player_unit, position, "action_burst_burn_target")
                record_local_player_damage(target_unit, self._player_unit, position)
            end)
        end)
    end

    mod:hook_safe(ActionFlamerGasBurst, "_process_hit", function(self, hit, targets, target_actors, player_unit, player_pos, side_system, dot_targets, t, is_server)
        pcall(function()
            if not _noc_is_local_warpfire_action(self) then
                return
            end

            local hit_actor = hit and hit[4]
            local hit_pos = hit and hit[1]
            if not hit_actor then
                return
            end

            local hit_unit = Actor.unit(hit_actor)
            _noc_record_local_warpfire_hit(hit_unit, player_unit, hit_pos)
        end)
    end)
end)

mod:hook_require("scripts/managers/minion/minion_ragdoll", function(MinionRagdoll)
    if type(MinionRagdoll) ~= "table"
        or type(MinionRagdoll.create_ragdoll) ~= "function"
        or rawget(MinionRagdoll, "__noc_create_ragdoll_hooked") == true then
        return
    end

    rawset(MinionRagdoll, "__noc_create_ragdoll_hooked", true)
    mod:hook(MinionRagdoll, "create_ragdoll", function(func, self, death_data)

        if not mod:get(ENABLED_SETTING_ID) then
            return func(self, death_data)
        end

        local unit = death_data and death_data.unit
        local category_key, should_remove = nil, false
        local native_only = false

        mod._noc_ragdoll_sequence = (mod._noc_ragdoll_sequence or 0) + 1
        local spawn_sequence = mod._noc_ragdoll_sequence

        if unit and type(unit) == "userdata" then
            category_key, should_remove = evaluate_unit_removal(unit)
            native_only = category_key == "native_only"

            if not native_only then
                mod._noc_ragdoll_registry = mod._noc_ragdoll_registry or setmetatable({}, { __mode = "k" })
                mod.ragdoll_removal_index = mod.ragdoll_removal_index or setmetatable({}, { __mode = "k" })
                mod._noc_ragdoll_registry[unit] = {
                    manager = self,
                    category_key = category_key,
                    spawn_sequence = spawn_sequence,
                    native_visible = should_remove ~= true,
                }

                if not should_remove then
                    mod:noc_queue_remove(unit)
                    show_unit(unit)
                end
            end
        end

        -- Let the game finish constructing/registering the ragdoll before hiding or
        -- destroying it. Touching the unit before the original function returns can
        -- race the engine's physics scene-query bookkeeping.
        local result = func(self, death_data)

        if unit and type(unit) == "userdata" and not native_only then
            if should_remove then
                hide_unit(unit)
            else
                show_unit(unit)
            end
        end

        if unit and type(unit) == "userdata" and not native_only and should_remove then
            local delay = get_delay_for_category(category_key)
            mod:noc_queue_upsert(self, unit, delay)
        end

        evict_expired_native_visible_ragdolls()

        return result
    end)
end)

local _noc_marker_session_initialized = false
local _noc_marker_game_session = nil
local _noc_marker_player_unit = nil

local function _noc_clear_marker_tracking_state()
    _recent_marked_units = {}
    _unit_info_cache = {}
    _pending_local_kill_signals = {}
    _pending_dead_marker_candidates = {}
    _local_player_damage_record = {}
    _local_player_warpfire_contact_record = {}
    _pending_marker_retries = {}
    _candidate_match_in_progress = false
    mod._noc_last_attacker_cache = {}
    mod._noc_pending_marker_spawn_contexts = {}
    mod._noc_next_match_t = 0
    mod._noc_next_marker_retry_t = 0

    for i = #kill_x_markers, 1, -1 do
        table.remove(kill_x_markers, i)
    end
end

local function _noc_refresh_marker_session_state()
    local game_session = Managers and Managers.state and Managers.state.game_session or nil

    if not game_session then
        if _noc_marker_session_initialized then
            _noc_clear_marker_tracking_state()
        end

        _noc_marker_session_initialized = false
        _noc_marker_game_session = nil
        _noc_marker_player_unit = nil
        return
    end

    local player_unit = get_local_player_unit()
    if not player_unit then
        return
    end

    if not _noc_marker_session_initialized then
        _noc_marker_session_initialized = true
        _noc_marker_game_session = game_session
        _noc_marker_player_unit = player_unit
        return
    end

    if game_session ~= _noc_marker_game_session or player_unit ~= _noc_marker_player_unit then
        _noc_clear_marker_tracking_state()
        _noc_marker_game_session = game_session
        _noc_marker_player_unit = player_unit
    end
end

mod.update = function(dt)
    if type(dt) ~= "number" then
        dt = 0
    end

    mod._noc_kill_marker_time = (mod._noc_kill_marker_time or 0) + dt
    local now = mod._noc_kill_marker_time or 0

    _noc_refresh_marker_session_state()

    if not mod._noc_last_dedup_cleanup or (now - mod._noc_last_dedup_cleanup) > 5 then
        mod._noc_last_dedup_cleanup = now
        for u, t in pairs(_recent_marked_units) do
            if (now - t) > _DEDUP_WINDOW then
                _recent_marked_units[u] = nil
            end
        end
        local cache = mod._noc_last_attacker_cache
        if cache then
            for u, _ in pairs(cache) do
                if not _recent_marked_units[u] then
                    cache[u] = nil
                end
            end
        end

        for u, info in pairs(_unit_info_cache) do
            local last_t = info and info.last_update_t or 0

            if (now - last_t) > 35 then
                _unit_info_cache[u] = nil
            end
        end

        cleanup_pending_local_kills()
        _prune_dead_marker_candidates(now)

        for u, retry in pairs(_pending_marker_retries) do
            if not retry
                or (retry.expire_t and now > retry.expire_t)
                or (retry.attempts or 0) >= _MAX_MARKER_RETRY_ATTEMPTS
                or _recent_marked_units[u] then
                _pending_marker_retries[u] = nil
            end
        end
    end

    if now >= (mod._noc_next_match_t or 0) then
        mod._noc_next_match_t = now + MATCH_POLL_INTERVAL
        _try_match_pending_local_kill_candidates()
    end

    if now >= (mod._noc_next_marker_retry_t or 0) then
        mod._noc_next_marker_retry_t = now + MARKER_RETRY_POLL_INTERVAL
        local processed_retries = 0

        -- Process marker retries in bounded batches to avoid burst-frame candidate scans.
        for u, retry in pairs(_pending_marker_retries) do
            if processed_retries >= MAX_MARKER_RETRIES_PER_TICK then
                break
            end

            if retry and now >= (retry.next_try_t or 0) then
                processed_retries = processed_retries + 1
                retry.attempts = (retry.attempts or 0) + 1
                retry.next_try_t = now + _MARKER_RETRY_INTERVAL
                local ok_spawn = pcall(spawn_x_marker_for_unit, u, retry.category_key, retry.attacking_unit, retry.fallback_position, true)

                if not ok_spawn then
                    _pending_marker_retries[u] = nil
                elseif _recent_marked_units[u] then
                    _pending_marker_retries[u] = nil
                elseif retry.expire_t and now > retry.expire_t then
                    _pending_marker_retries[u] = nil
                elseif retry.attempts >= _MAX_MARKER_RETRY_ATTEMPTS then
                    _pending_marker_retries[u] = nil
                end
            end
        end

        if processed_retries > 0 then
            _try_match_pending_local_kill_candidates()
        end
    end

    local queue = mod.ragdoll_removal_queue
    local markers = kill_x_markers

    local runtime = mod._noc_marker_runtime or _noc_refresh_marker_runtime_settings()
    local corpse_removal_enabled = runtime.enabled == true

    if not corpse_removal_enabled then

        if queue then
            for i = #queue, 1, -1 do
                table.remove(queue, i)
            end
        end
        mod.ragdoll_removal_index = setmetatable({}, { __mode = "k" })
    end

    if corpse_removal_enabled and queue and #queue > 0 then
        local removals_this_frame = 0

        for i = #queue, 1, -1 do
            local entry = queue[i]
            local manager = entry and entry.manager
            local unit = entry and entry.unit
            local drop_entry = false

            local time_left = entry and entry.time_left
            if entry then
                entry.age = (entry.age or 0) + dt
            end
            if entry and time_left ~= nil then
                time_left = time_left - dt
                entry.time_left = time_left
            end

            if entry and entry.removed then
                drop_entry = true
            elseif not unit
                or is_native_only_unit(unit)
                or is_unit_deleted_handle(unit)
                or is_unit_marked_for_deletion(unit)
                or (entry and (entry.age or 0) >= MAX_HIDDEN_UNIT_TRACKING_AGE) then
                drop_entry = true
            else
                -- Force the base body and all separately spawned equipment/gore
                -- units hidden throughout the safety delay. This catches death
                -- animations, LOD swaps, and stumps created after the first hide.
                hide_unit(unit)

                if not time_left or time_left <= 0 then
                    if not manager then
                        -- Early death signals arrive before create_ragdoll. Keep
                        -- tracking visually; that later hook supplies the manager.
                        entry.time_left = RAGDOLL_REMOVE_RETRY_DELAY
                    elseif removals_this_frame >= MAX_RAGDOLL_REMOVALS_PER_FRAME then
                        entry.time_left = RAGDOLL_REMOVE_RETRY_DELAY
                    else
                        removals_this_frame = removals_this_frame + 1

                        local removed_ok = false
                        if type(manager.remove_ragdoll_safe) == "function" then
                            removed_ok = pcall(function()
                                manager:remove_ragdoll_safe(unit)
                            end)
                        elseif type(manager._remove_ragdoll) == "function" then
                            removed_ok = pcall(function()
                                manager:_remove_ragdoll(unit)
                            end)
                        end

                        if removed_ok then
                            drop_entry = true
                        else
                            -- Never bypass MinionRagdoll ownership with a direct
                            -- unit-spawner delete. After bounded failures, retain
                            -- visual hiding only and let the engine clean it up.
                            entry.failed_removals = (entry.failed_removals or 0) + 1
                            if entry.failed_removals >= 3 then
                                entry.manager = nil
                                entry.failed_removals = 0
                            end
                            entry.time_left = RAGDOLL_REMOVE_RETRY_DELAY
                        end
                    end
                end
            end

            if drop_entry then
                if unit and mod.ragdoll_removal_index then
                    mod.ragdoll_removal_index[unit] = nil
                end
                if unit and mod._noc_ragdoll_registry then
                    mod._noc_ragdoll_registry[unit] = nil
                end
                table.remove(queue, i)
            end
        end
    end

    if markers and #markers > 0 then
        local event_manager = Managers and Managers.event

        for i = #markers, 1, -1 do
            local marker = markers[i]
            local id = marker and marker.id

            local duration = marker and marker.duration
            if type(duration) ~= "number" then
                duration = mod:noc_get_x_marker_value(X_MARKER_DURATION_SETTING_ID, 1.5)
                if type(duration) ~= "number" then
                    duration = 1.5
                end
                duration = math_clamp(duration, 0, 10)
            end

            local spawn_t = marker and marker.spawn_t
            local time_left

            if spawn_t ~= nil then
                time_left = duration - (now - spawn_t)
            else
                time_left = marker and marker.time_left
                if time_left == nil then
                    time_left = duration
                end
                time_left = time_left - dt
                marker.time_left = time_left
            end

            if duration <= 0 or not time_left or time_left <= 0 then
                if event_manager and id then
                    pcall(function()
                        event_manager:trigger("remove_world_marker", id)
                    end)
                end
                table.remove(markers, i)
            end
        end
    end
end

mod._noc_ragdoll_registry = mod._noc_ragdoll_registry or setmetatable({}, { __mode = "k" })
mod.ragdoll_removal_index = mod.ragdoll_removal_index or setmetatable({}, { __mode = "k" })

function mod:noc_queue_upsert(manager, unit, time_left)
    if is_native_only_unit(unit) then
        self:noc_queue_remove(unit)
        return
    end
    if not unit
        or type(unit) ~= "userdata"
        or is_unit_deleted_handle(unit)
        or is_unit_marked_for_deletion(unit) then
        return
    end

    time_left = _normalize_ragdoll_remove_delay(time_left)

    local queue = mod.ragdoll_removal_queue
    if not queue then
        queue = {}
        mod.ragdoll_removal_queue = queue
    end

    local index = mod.ragdoll_removal_index
    if not index then
        index = setmetatable({}, { __mode = "k" })
        mod.ragdoll_removal_index = index
    end

    local e = index[unit]
    if e then
        local manager_added = manager ~= nil and manager ~= e.manager
        e.manager = manager or e.manager
        e.time_left = time_left
        e.removed = nil
        e.failed_removals = nil
        if manager_added then
            -- A newly created ragdoll gets its own full safety window before
            -- the first engine-level removal attempt.
            e.age = 0
        end
        return
    end

    e = {
        manager = manager,
        unit = unit,
        time_left = time_left,
        age = 0,
    }
    queue[#queue + 1] = e
    index[unit] = e
end

function mod:noc_queue_remove(unit)
    local queue = mod.ragdoll_removal_queue
    if not queue or not unit then
        return
    end

    local index = mod.ragdoll_removal_index
    if index then
        local e = index[unit]
        if e then
            e.removed = true
            index[unit] = nil
        end
    end

    for i = #queue, 1, -1 do
        local e = queue[i]
        if e and e.unit == unit then
            table.remove(queue, i)
        end
    end
end

function mod:noc_refresh_ragdolls()
    local registry = mod._noc_ragdoll_registry
    if not registry then
        return
    end

    local enabled = mod:get(ENABLED_SETTING_ID) == true

    for unit, entry in pairs(registry) do
        if not is_unit_alive(unit) or is_unit_marked_for_deletion(unit) then
            registry[unit] = nil
        elseif entry then
            local category_key, should_remove = evaluate_unit_removal(unit)

            if category_key == "native_only" then
                mod:noc_queue_remove(unit)
                show_unit(unit)
                registry[unit] = nil
            elseif enabled and should_remove then
                entry.category_key = category_key
                entry.native_visible = false
                hide_unit(unit)
                mod:noc_queue_upsert(entry.manager, unit, get_delay_for_category(category_key))
            else
                entry.category_key = category_key or entry.category_key
                entry.native_visible = enabled
                mod:noc_queue_remove(unit)
                show_unit(unit)
            end
        end
    end

    evict_expired_native_visible_ragdolls()
end

function mod.on_setting_changed(setting_id)
    if mod._noc_refresh_marker_runtime_settings then
        mod._noc_refresh_marker_runtime_settings()
    end

    if setting_id == ENABLED_SETTING_ID
        or setting_id == REMOVE_REGULAR_SETTING_ID
        or setting_id == REMOVE_ELITE_SETTING_ID
        or setting_id == REMOVE_SPECIALIST_SETTING_ID
        or setting_id == REMOVE_BOSS_SETTING_ID
        or setting_id == REGULAR_DELAY_SETTING_ID
        or setting_id == ELITE_DELAY_SETTING_ID
        or setting_id == SPECIALIST_DELAY_SETTING_ID
        or setting_id == BOSS_DELAY_SETTING_ID then
        mod:noc_refresh_ragdolls()
    end
end

local _noc_processed_deaths = setmetatable({}, { __mode = "k" })

mod:hook_require("scripts/extension_systems/health/health_system", function(HealthSystem)
    if type(HealthSystem) ~= "table"
        or type(HealthSystem._update_is_dead_status_husk) ~= "function"
        or rawget(HealthSystem, "__noc_update_husk_dead_hooked") == true then
        return
    end

    rawset(HealthSystem, "__noc_update_husk_dead_hooked", true)

    mod:hook_safe(HealthSystem, "_update_is_dead_status_husk", function(self, dt, t)
        local now = _noc_now()
        if now < (mod._noc_next_husk_dead_scan_t or 0) then
            return
        end
        mod._noc_next_husk_dead_scan_t = now + HUSK_DEATH_SCAN_INTERVAL

        -- HealthSystem already scans husks every frame, so this fallback scan is throttled.
        for unit, extension in pairs(self._husk_health_extensions) do
            if extension.is_dead and not _noc_processed_deaths[unit] then
                _noc_processed_deaths[unit] = true

                pcall(function()
                    hide_dead_unit_immediately(unit, nil)

                    local runtime = mod._noc_marker_runtime
                    if not runtime or runtime.x_marker_enabled ~= true then
                        return
                    end

                    local category_key = resolve_category_key(unit, get_unit_category_key_only(unit))
                    if not is_marker_category(category_key) then return end

                    local position = safe_get_unit_position(unit) or get_cached_position(unit)

                    register_dead_marker_candidate(unit, category_key, nil, position, nil, "husk_is_dead")

                    local confirmed = get_cached_is_local_kill(unit)

                    if not confirmed then
                        confirmed = try_bind_local_kill_signal_to_unit(unit, nil, position)
                    end

                    if confirmed then
                        confirm_local_player_kill(unit, nil, position)
                        cache_confirmed_kill(unit, nil, category_key, position)
                        spawn_x_marker_for_unit(unit, category_key, nil, position)
                    else
                        queue_marker_retry(unit, category_key, nil, position)
                    end
                end)
            end
        end
    end)
end)

-- This event fires as soon as a replicated husk flips to dead. It avoids the
-- visible delay of waiting for the throttled fallback scan or ragdoll creation.
mod._noc_on_unit_died = function(self, unit)
    pcall(function()
        hide_dead_unit_immediately(unit, nil)
    end)
end

local function ensure_unit_died_event_registered()
    if mod._noc_unit_died_event_registered then
        return
    end

    local event_manager = Managers and Managers.event
    if not event_manager or type(event_manager.register) ~= "function" then
        return
    end

    local ok = pcall(event_manager.register, event_manager, mod, "unit_died", "_noc_on_unit_died")
    if ok then
        mod._noc_unit_died_event_registered = true
    end
end

local function ensure_unit_died_event_unregistered()
    if not mod._noc_unit_died_event_registered then
        return
    end

    local event_manager = Managers and Managers.event
    if event_manager and type(event_manager.unregister) == "function" then
        pcall(event_manager.unregister, event_manager, mod, "unit_died")
    end

    mod._noc_unit_died_event_registered = false
end

mod:hook_require("scripts/managers/minion/minion_death_manager", function(MinionDeathManager)
    if type(MinionDeathManager) ~= "table"
        or rawget(MinionDeathManager, "__noc_death_manager_hooks_installed") == true then
        return
    end

    rawset(MinionDeathManager, "__noc_death_manager_hooks_installed", true)

    if type(MinionDeathManager.die) == "function" then
        mod:hook(MinionDeathManager, "die", function(func, self, unit, attacking_unit_or_nil, attack_direction, hit_zone_name_or_nil, damage_profile, attack_type_or_nil, herding_template_or_nil, is_critical_strike_or_nil, damage_type_or_nil, ...)
            local already_dead = false

            if BLACKBOARDS and unit then
                local bb = BLACKBOARDS[unit]
                local death_component = bb and bb.death
                already_dead = death_component and death_component.is_dead == true or false
            end

            local health_attacker, health_hit_pos = get_health_kill_context(unit)
            local resolved_attacker = attacking_unit_or_nil or health_attacker or get_cached_confirmed_attacker(unit)
            local fallback_position = safe_get_unit_position(unit) or health_hit_pos or get_cached_position(unit)
            local damage_profile_name = _noc_damage_profile_name_from_profile(damage_profile)
            local category_key = nil
            local instant_hide_category = nil
            local should_instant_hide = false

            if unit and type(unit) == "userdata" then
                instant_hide_category, should_instant_hide = get_instant_hide_context(unit)
                category_key = get_unit_category_key_only(unit)
                precache_unit_info(unit, resolved_attacker, fallback_position)

                register_dead_marker_candidate(unit, category_key, resolved_attacker, fallback_position, nil, "death_manager_die", damage_profile_name)
            end

            local result = func(self, unit, attacking_unit_or_nil, attack_direction, hit_zone_name_or_nil, damage_profile, attack_type_or_nil, herding_template_or_nil, is_critical_strike_or_nil, damage_type_or_nil, ...)

            if unit and type(unit) == "userdata" and not already_dead then
                keep_dead_unit_hidden(unit, instant_hide_category, should_instant_hide, nil)
                category_key = resolve_category_key(unit, category_key)
                cache_confirmed_kill(unit, resolved_attacker, category_key, fallback_position)
                spawn_x_marker_for_unit(unit, category_key, resolved_attacker, fallback_position)
            end

            return result
        end)
    end

    local function _hook_hide(fn_name, also_spawn_marker)
        local f = MinionDeathManager and MinionDeathManager[fn_name]
        if type(f) == "function" then
            mod:hook(MinionDeathManager, fn_name, function(func, self, unit, ...)
                local category_key, should_remove = nil, false
                local health_attacker, health_hit_pos = get_health_kill_context(unit)
                local resolved_attacker = health_attacker or get_cached_confirmed_attacker(unit)
                local fallback_position = safe_get_unit_position(unit) or health_hit_pos or get_cached_position(unit)
                local damage_profile_name = nil

                if fn_name == "set_dead" then
                    damage_profile_name = _noc_damage_profile_name_from_profile(select(3, ...))
                elseif fn_name == "client_finalize_death" then
                    pcall(function()
                        local death_data = self and self._minions_awaiting_death and self._minions_awaiting_death[unit]
                        damage_profile_name = death_data and death_data.damage_profile_name or nil
                    end)
                end

                if mod:get(ENABLED_SETTING_ID) and type(unit) == "userdata" then
                    category_key, should_remove = get_instant_hide_context(unit)
                    precache_unit_info(unit, resolved_attacker, fallback_position)
                    if should_remove then
                        keep_dead_unit_hidden(unit, category_key, should_remove, nil)
                    end
                end

                local res = func(self, unit, ...)

                if should_remove then
                    hide_unit(unit)
                end

                if also_spawn_marker and unit and type(unit) == "userdata" then
                    pcall(function()
                        if not mod:get(X_MARKER_ENABLED_SETTING_ID) then
                            return
                        end

                        local mk_category = resolve_category_key(unit, category_key)
                        if not is_marker_category(mk_category) then
                            return
                        end

                        register_dead_marker_candidate(unit, mk_category, resolved_attacker, fallback_position, nil, fn_name, damage_profile_name)

                        if not resolved_attacker then
                            local confirmed_local = get_cached_is_local_kill(unit)

                            if not confirmed_local then
                                confirmed_local = try_bind_local_kill_signal_to_unit(unit, resolved_attacker, fallback_position)
                            end

                            if confirmed_local then
                                confirm_local_player_kill(unit, resolved_attacker, fallback_position)
                            else

                                queue_marker_retry(unit, mk_category, resolved_attacker, fallback_position)
                                return
                            end
                        end

                        cache_confirmed_kill(unit, resolved_attacker, mk_category, fallback_position)
                        spawn_x_marker_for_unit(unit, mk_category, resolved_attacker, fallback_position)
                    end)
                end

                return res
            end)
        end
    end

    _hook_hide("set_dead", true)
    _hook_hide("client_finalize_death", true)

    if type(MinionDeathManager.rpc_minion_set_dead) == "function" then
        mod:hook_safe(MinionDeathManager, "rpc_minion_set_dead", function(self, channel_id, unit_id, attack_direction, hit_zone_id, damage_profile_id, do_ragdoll_push, herding_template_id_or_nil)
            pcall(function()
                local unit = Managers.state.unit_spawner:unit(unit_id)
                if not unit or type(unit) ~= "userdata" then
                    return
                end

                hide_dead_unit_immediately(unit, nil)

                local fallback_position = safe_get_unit_position(unit) or get_cached_position(unit)
                local category_key = resolve_category_key(unit, get_unit_category_key_only(unit))
                local damage_profile_name = _noc_damage_profile_name_from_id(damage_profile_id)

                if not is_marker_category(category_key) then
                    return
                end

                register_dead_marker_candidate(unit, category_key, nil, fallback_position, unit_id, "rpc_minion_set_dead", damage_profile_name)

                local confirmed_local = get_cached_is_local_kill(unit)

                if not confirmed_local then
                    confirmed_local = try_bind_local_kill_signal_to_unit(unit, nil, fallback_position, unit_id)
                end

                if not confirmed_local then
                    local health_confirmed, health_atk = ensure_local_damage_evidence_from_health(unit, fallback_position)
                    if health_confirmed and health_atk and is_local_player_unit and is_local_player_unit(health_atk) then
                        confirmed_local = true
                        confirm_local_player_kill(unit, health_atk, fallback_position)
                    end
                end

                if confirmed_local then
                    confirm_local_player_kill(unit, nil, fallback_position)
                    cache_confirmed_kill(unit, nil, category_key, fallback_position)
                    spawn_x_marker_for_unit(unit, category_key, nil, fallback_position)
                else

                    queue_marker_retry(unit, category_key, nil, fallback_position)
                end
            end)
        end)
    end
end)

local function hook_combat_feed_kill_once(HudElementCombatFeed)
    if type(HudElementCombatFeed) ~= "table" then
        return
    end

    if rawget(HudElementCombatFeed, "__noc_event_combat_feed_kill_hooked") == true then
        return
    end

    if type(HudElementCombatFeed.event_combat_feed_kill) ~= "function" then
        return
    end

    rawset(HudElementCombatFeed, "__noc_event_combat_feed_kill_hooked", true)

    local ok, err = pcall(function()
        mod:hook_safe(HudElementCombatFeed, "event_combat_feed_kill", function(self, attacking_unit, attacked_unit)
            if not attacked_unit or type(attacked_unit) ~= "userdata" then
                return
            end

            local category_key = resolve_category_key(attacked_unit, nil)
            if not is_marker_category(category_key) then
                return
            end

            local fallback_pos = nil
            local dmg_rec = _local_player_damage_record[attacked_unit]
            if dmg_rec and dmg_rec.position then
                fallback_pos = dmg_rec.position
            end
            if not fallback_pos then
                fallback_pos = get_cached_position(attacked_unit)
            end
            if not fallback_pos then
                fallback_pos = safe_get_unit_position(attacked_unit)
            end

            local confirmed_local = false
            if attacking_unit and is_local_player_unit and is_local_player_unit(attacking_unit) then
                confirmed_local = true
            end
            if not confirmed_local then
                confirmed_local = try_bind_local_kill_signal_to_unit(attacked_unit, attacking_unit, fallback_pos)
            end

            if confirmed_local then
                confirm_local_player_kill(attacked_unit, attacking_unit, fallback_pos)
            end

            cache_confirmed_kill(attacked_unit, attacking_unit, category_key, fallback_pos)
            spawn_x_marker_for_unit(attacked_unit, category_key, attacking_unit, fallback_pos)
        end)
    end)

    if not ok then
        rawset(HudElementCombatFeed, "__noc_event_combat_feed_kill_hooked", false)
end
end

mod:hook_require("scripts/ui/hud/elements/combat_feed/hud_element_combat_feed", function(HudElementCombatFeed)
    hook_combat_feed_kill_once(HudElementCombatFeed)
end)

mod:hook_require("scripts/managers/attack_report/attack_report_manager", function(AttackReportManager)
    if type(AttackReportManager) ~= "table"
        or rawget(AttackReportManager, "__noc_attack_report_hooks_installed") == true then
        return
    end

    rawset(AttackReportManager, "__noc_attack_report_hooks_installed", true)

    local _attack_results = nil
    pcall(function()
        local AttackSettings = require("scripts/settings/damage/attack_settings")
        _attack_results = AttackSettings and AttackSettings.attack_results
    end)

    local function _is_died_result(attack_result)
        if attack_result == "died" then
            return true
        end
        if _attack_results and attack_result == _attack_results.died then
            return true
        end
        return false
    end

    if type(AttackReportManager.rpc_add_attack_result) == "function" then
        mod:hook_safe(AttackReportManager, "rpc_add_attack_result", function(self, channel_id, damage_profile_id, attacked_unit_id, attacked_unit_is_level_unit, attacking_unit_id, attack_direction, hit_world_position, hit_weakspot, damage, attack_result_id, attack_type_id, damage_efficiency_id, is_critical_strike)

            local attack_result_name = nil
            local damage_profile_name = nil
            pcall(function()
                local NetworkLookup = rawget(_G, "NetworkLookup")
                if NetworkLookup and NetworkLookup.attack_results then
                    attack_result_name = NetworkLookup.attack_results[attack_result_id]
                end
                if NetworkLookup and NetworkLookup.damage_profile_templates then
                    damage_profile_name = NetworkLookup.damage_profile_templates[damage_profile_id]
                end
            end)
            if not _is_died_result(attack_result_name) then
                return
            end

            local resolved_attacked_unit = nil
            if attacked_unit_id then
                pcall(function()
                    local unit_spawner = Managers and Managers.state and Managers.state.unit_spawner
                    if unit_spawner then
                        resolved_attacked_unit = unit_spawner:unit(attacked_unit_id, attacked_unit_is_level_unit)
                    end
                end)
            end

            local attacking_unit = nil
            pcall(function()
                local unit_spawner = Managers and Managers.state and Managers.state.unit_spawner
                if unit_spawner and attacking_unit_id then
                    attacking_unit = unit_spawner:unit(attacking_unit_id)
                end
            end)

            local is_local_attacker = attacking_unit and is_local_player_unit and is_local_player_unit(attacking_unit)

            if not is_local_attacker and attacking_unit_id then
                local local_player_unit = get_local_player_unit()
                local local_player_unit_id = local_player_unit and get_unit_network_id(local_player_unit) or nil
                is_local_attacker = (local_player_unit_id ~= nil and local_player_unit_id == attacking_unit_id)
            end

            if is_local_attacker and resolved_attacked_unit and type(resolved_attacked_unit) == "userdata" then
                pcall(function()
                    local fallback_attacker = attacking_unit or get_local_player_unit() or get_cached_confirmed_attacker(resolved_attacked_unit) or get_cached_last_damage_attacker(resolved_attacked_unit)
                    local fallback_position = _clone_position(hit_world_position) or safe_get_unit_position(resolved_attacked_unit) or get_cached_position(resolved_attacked_unit)
                    local category_key = resolve_category_key(resolved_attacked_unit, get_unit_category_key_only(resolved_attacked_unit))

                    register_dead_marker_candidate(resolved_attacked_unit, category_key, fallback_attacker, fallback_position, attacked_unit_id, "rpc_add_attack_result_exact", damage_profile_name)
                    precache_unit_info(resolved_attacked_unit, fallback_attacker, fallback_position)
                    record_local_player_damage(resolved_attacked_unit, fallback_attacker, fallback_position)
                    confirm_local_player_kill(resolved_attacked_unit, fallback_attacker, fallback_position)
                    cache_confirmed_kill(resolved_attacked_unit, fallback_attacker, category_key, fallback_position)

                    if is_marker_category(category_key) then
                        spawn_x_marker_for_unit(resolved_attacked_unit, category_key, fallback_attacker, fallback_position)
                    end

                    hide_dead_unit_immediately(resolved_attacked_unit, nil)
                end)

                return
            end

            if is_local_attacker then

                local now = _noc_now()
                _pending_local_kill_signals[#_pending_local_kill_signals + 1] = {
                    t = now,
                    position = _clone_position(hit_world_position),
                    unit_id = attacked_unit_id,
                    damage_profile_name = damage_profile_name,
                    damage_profile_t = now,
                }
                _try_match_pending_local_kill_candidates()
            end
        end)
    end

    if type(AttackReportManager._process_attack_result) == "function" then
        mod:hook_safe(AttackReportManager, "_process_attack_result", function(self, buffer_data)
            if not buffer_data then
                return
            end

            local attacked_unit = buffer_data.attacked_unit
            if not attacked_unit or type(attacked_unit) ~= "userdata" then
                return
            end

            local attacking_unit = buffer_data.attacking_unit
            local box = buffer_data.hit_world_position
            local hit_world_position = _noc_normalize_position(box)

            if attacking_unit and is_local_player_unit and is_local_player_unit(attacking_unit) then

                record_local_player_damage(attacked_unit, attacking_unit, hit_world_position)
            end

            local attack_result = buffer_data.attack_result
            if not _is_died_result(attack_result) then
                return
            end

            local category_key = resolve_category_key(attacked_unit, get_unit_category_key_only(attacked_unit))

            if attacking_unit and is_local_player_unit and is_local_player_unit(attacking_unit) then
                confirm_local_player_kill(attacked_unit, attacking_unit, hit_world_position)
            elseif not attacking_unit then
                try_bind_local_kill_signal_to_unit(attacked_unit, attacking_unit, hit_world_position)
            end

            cache_confirmed_kill(attacked_unit, attacking_unit, category_key, hit_world_position)
            spawn_x_marker_for_unit(attacked_unit, category_key, attacking_unit, hit_world_position)
            hide_dead_unit_immediately(attacked_unit, nil)
        end)
    end

    mod:hook_safe(AttackReportManager, "add_attack_result", function(self, damage_profile, attacked_unit, attacking_unit, attack_direction, hit_world_position, hit_weakspot, damage, attack_result, attack_type, damage_efficiency, is_critical_strike, ...)
        local damage_profile_name = _noc_damage_profile_name_from_profile(damage_profile)

        if attacked_unit and type(attacked_unit) == "userdata" then
            pcall(precache_unit_info, attacked_unit, attacking_unit, hit_world_position)

            if attacking_unit and is_local_player_unit and is_local_player_unit(attacking_unit) then

                record_local_player_damage(attacked_unit, attacking_unit, hit_world_position)
            end
        end

        if not _is_died_result(attack_result) then
            return
        end

        if not attacked_unit or type(attacked_unit) ~= "userdata" then

            if attacking_unit and is_local_player_unit and is_local_player_unit(attacking_unit) then
                local now = _noc_now()
                _pending_local_kill_signals[#_pending_local_kill_signals + 1] = {
                    t = now,
                    position = hit_world_position and _clone_position(hit_world_position) or nil,
                    damage_profile_name = damage_profile_name,
                    damage_profile_t = now,
                }
                _try_match_pending_local_kill_candidates()
            end
            return
        end

        if attacking_unit then
            mod._noc_last_attacker_cache[attacked_unit] = attacking_unit
        end

        local category_key = resolve_category_key(attacked_unit, get_unit_category_key_only(attacked_unit))
        register_dead_marker_candidate(attacked_unit, category_key, attacking_unit, hit_world_position, nil, "attack_report_add_attack_result", damage_profile_name)

        if attacking_unit and is_local_player_unit and is_local_player_unit(attacking_unit) then
            confirm_local_player_kill(attacked_unit, attacking_unit, hit_world_position)
        elseif not attacking_unit then
            try_bind_local_kill_signal_to_unit(attacked_unit, attacking_unit, hit_world_position)
        end

        cache_confirmed_kill(attacked_unit, attacking_unit, category_key, hit_world_position)

        spawn_x_marker_for_unit(attacked_unit, category_key, attacking_unit, hit_world_position)

        hide_dead_unit_immediately(attacked_unit, nil)
    end)
end)

local function _noc_clear_corpse_tracking_state()
    _noc_processed_deaths = setmetatable({}, { __mode = "k" })
    mod._noc_ragdoll_registry = setmetatable({}, { __mode = "k" })
    mod._noc_ragdoll_sequence = 0
    mod.ragdoll_removal_queue = {}
    mod.ragdoll_removal_index = setmetatable({}, { __mode = "k" })
end

local function _noc_restore_tracked_ragdolls()
    local registry = mod._noc_ragdoll_registry
    if not registry then
        return
    end

    for unit, _ in pairs(registry) do
        if is_unit_alive(unit) and not is_unit_marked_for_deletion(unit) then
            mod:noc_queue_remove(unit)
            show_unit(unit)
        end
    end
end

mod.on_all_mods_loaded = function()
    ensure_unit_died_event_registered()
    mod:info("[NoCorpses] Build: " .. mod.version)
end

mod.on_enabled = function(initial_call)
    _noc_clear_corpse_tracking_state()
    ensure_unit_died_event_registered()
end

mod.on_disabled = function(initial_call)
    _noc_restore_tracked_ragdolls()
    _noc_clear_corpse_tracking_state()
    ensure_unit_died_event_unregistered()
end

mod.on_game_state_changed = function(status, state_name)
    if state_name == "StateGameplay" and (status == "enter" or status == "exit") then
        _noc_clear_corpse_tracking_state()
    end
end

mod.on_unload = function()
    ensure_unit_died_event_unregistered()
    _noc_restore_tracked_ragdolls()
    _recent_marked_units = {}
    _unit_info_cache = {}
    _pending_local_kill_signals = {}
    _pending_dead_marker_candidates = {}
    _local_player_damage_record = {}
    _local_player_warpfire_contact_record = {}
    _pending_marker_retries = {}
    mod._noc_last_attacker_cache = {}
    breed_category_cache = {}
    _noc_clear_corpse_tracking_state()
    if mod.kill_x_markers then
        mod.kill_x_markers = {}
        kill_x_markers = mod.kill_x_markers
    end
    mod._noc_pending_marker_spawn_contexts = {}
end
