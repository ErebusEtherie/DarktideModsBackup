-- Ranked automatic target choice for the local player's two companions.
-- Native selection runs first so combat, mission, manual mark, and rescue rules remain authoritative.
local Priorities = {}
-- This helper belongs to Input Mod; no HUD or external compatibility dependency.
-- Native resource is expressed in resource units. Convert to CHARGE units so
-- the existing 0.25-charge skull command threshold remains correct for builds
-- with multiple charges or a modified cost per charge.
function Priorities.remaining_charge_units(ability,kind)
    if not ability then return end
    local function finite(value) return type(value)=="number" and value==value and math.abs(value)<math.huge end
    if type(ability.remaining_ability_capacitance)=="function" then
        local ok,value=pcall(ability.remaining_ability_capacitance,ability,kind)
        if ok and finite(value) then return math.max(0,value) end
        return
    end
    if type(ability.remaining_ability_resource)~="function" or type(ability.get_ability_resource_cost_per_charge)~="function" then return end
    local ok,value=pcall(ability.remaining_ability_resource,ability,kind)
    local cost_ok,cost=pcall(ability.get_ability_resource_cost_per_charge,ability,kind)
    if ok and cost_ok and finite(value) and finite(cost) and cost>0 then return math.max(0,value/cost) end
end

-- Read the game's own tag eligibility predicate; never replace it or its constants.
-- The September update validates aim as well as ordinary visibility. Selecting a
-- rejected high-priority target would otherwise monopolize the request cooldown.
function Priorities.create_tag_validator(tag_class)
    local set_tag = tag_class and tag_class.set_tag
    if type(set_tag)=="function" and debug and type(debug.getupvalue)=="function" then
        for i=1,64 do
            local ok,name,value=pcall(debug.getupvalue,set_tag,i)
            if not ok or not name then break end
            if name=="_tagger_is_looking_at_target" and type(value)=="function" then
                return function(tag_system,owner,target)
                    local valid,result=pcall(value,owner,target,tag_system._physics_world)
                    return valid and result==true
                end,true
            end
        end
    end
    -- Older builds lack this predicate. Native set_tag remains authoritative
    -- if a later build hides or renames it; no request/RPC validation is bypassed.
    return function() return true end,false
end

Priorities.choices = {
    "none", "disablers", "specialists", "elites", "gunners", "reapers", "shotgunners", "bosses",
    "monstrosities", "attacking_daemonhosts", "human_bosses", "crushers",
    "trappers", "hounds", "mutants", "flamers", "bombers", "snipers",
    "ragers", "maulers", "bulwarks", "pox_bursters",
}

local defaults = {
    "disablers", "gunners", "snipers", "reapers", "shotgunners",
    "specialists", "elites", "bosses", "none", "none",
}

local previous_defaults = {
    "disablers", "specialists", "elites", "bosses", "none",
    "none", "none", "none", "none", "none",
}

local disabler_order = {
    renegade_netgunner = 1,
    chaos_hound = 2, chaos_armored_hound = 2, chaos_hound_mutator = 2,
    cultist_mutant = 3, cultist_mutant_mutator = 3,
}

local specialist_order = {
    cultist_grenadier = 2, -- tox/gas bomber
    renegade_grenadier = 3, -- fire bomber
    renegade_flamer = 4, renegade_flamer_mutator = 4,
    cultist_flamer = 5, -- tox flamer
    renegade_sniper = 6,
}

local function specialist_position(name)
    if name:find("gasser", 1, true) or name:find("gas", 1, true)
        and not name:find("grenadier", 1, true) then return 1 end
    return specialist_order[name]
end

local function category_position(choice, breed)
    local name = breed.name or ""
    local tags = breed.tags or {}
    if choice == "disablers" then return disabler_order[name] or 9 end
    if choice == "specialists" then return specialist_position(name) or 9 end
    if choice == "bosses" then
        -- Daemonhosts count as human-sized bosses despite their monster tag.
        return tags.monster and not tags.witch and 1 or 2
    end
    return 0
end

function Priorities.read_settings(mod, family)
    local ignore_bursters = mod:get(family .. "_ignore_bursters")
    if ignore_bursters == nil then ignore_bursters = family ~= "dog" end
    local result = {enabled = mod:get(family .. "_auto_target") == true,
        family = family,
        ignore_bursters = ignore_bursters ~= false,
        closest_mode = mod:get(family .. "_priority_mode") == false,
        ranks = {}}
    for i = 1, 10 do
        result.ranks[i] = mod:get(family .. "_rank_" .. i) or defaults[i]
    end
    return result
end

local function daemonhost_attacking(unit)
    local blackboard = BLACKBOARDS and BLACKBOARDS[unit]
    local perception = blackboard and blackboard.perception
    if perception then return perception.aggro_state == "aggroed" end
    -- Husk units have no server blackboard. Daemonhost stage is replicated.
    local ok, stage = pcall(function()
        local state = Managers and Managers.state
        local session = state and state.game_session and state.game_session:game_session()
        local id = state and state.unit_spawner and state.unit_spawner:game_object_id(unit)
        if session and id then return GameSession.game_object_field(session, id, "stage") end
    end)
    return ok and stage == 6
end
Priorities.daemonhost_attacking = daemonhost_attacking

function Priorities.category_matches(choice, breed, unit)
    local tags = breed.tags or {}
    local name = breed.name or ""
    if choice == "none" then return false end
    if choice == "attacking_daemonhosts" then return tags.witch and daemonhost_attacking(unit) end
    if tags.witch and not daemonhost_attacking(unit) then return false end
    if choice == "disablers" then return disabler_order[name] ~= nil or tags.disabler end
    if choice == "specialists" then return specialist_position(name) ~= nil end
    if choice == "elites" then return tags.elite end
    if choice == "gunners" then return name == "renegade_gunner"
        or name == "cultist_gunner" or name == "renegade_plasma_gunner" end
    if choice == "shotgunners" then return name == "renegade_shocktrooper"
        or name == "cultist_shocktrooper" end
    if choice == "bosses" then return breed.is_boss end
    if choice == "monstrosities" then return tags.monster and not tags.witch end
    if choice == "human_bosses" then return breed.is_boss and (not tags.monster or tags.witch) end
    if choice == "crushers" then return name == "chaos_ogryn_executor" end
    if choice == "reapers" then return name == "chaos_ogryn_gunner" end
    if choice == "trappers" then return name == "renegade_netgunner" end
    if choice == "hounds" then return name == "chaos_hound" or name == "chaos_armored_hound" end
    if choice == "mutants" then return name == "cultist_mutant" or name == "cultist_mutant_mutator" end
    if choice == "flamers" then return name == "cultist_flamer" or name == "renegade_flamer"
        or name == "renegade_flamer_mutator" end
    if choice == "bombers" then return name == "renegade_grenadier" or name == "cultist_grenadier" end
    if choice == "snipers" then return name == "renegade_sniper" end
    if choice == "ragers" then return name:find("berzerker", 1, true) ~= nil end
    if choice == "maulers" then return name == "renegade_executor" end
    if choice == "bulwarks" then return name == "chaos_ogryn_bulwark" end
    if choice == "pox_bursters" then return name == "chaos_poxwalker_bomber" end
    return false
end

function Priorities.rank(config, breed, unit)
    if not breed then return math.huge end
    local tags = breed.tags or {}
    if tags.witch and not daemonhost_attacking(unit) then return math.huge end
    if config.ignore_bursters and breed.name == "chaos_poxwalker_bomber" then return math.huge end
    for i = 1, 10 do
        local choice = config.ranks[i]
        if Priorities.category_matches(choice, breed, unit) then
            return i * 100 + category_position(choice, breed)
        end
    end
    return math.huge
end

function Priorities.score(config, breed, unit)
    if not config.closest_mode then return Priorities.rank(config, breed, unit) end
    if not breed then return math.huge end
    local tags = breed.tags or {}
    if tags.witch and not daemonhost_attacking(unit) then return math.huge end
    if config.ignore_bursters and breed.name == "chaos_poxwalker_bomber" then return math.huge end
    -- Nearest mode still means nearest meaningful dog target. The previous
    -- unrestricted score let a nearby trash mob take a living mark indefinitely.
    if config.family == "dog" and not (tags.elite or tags.special or tags.disabler
        or tags.monster or breed.is_boss) then return math.huge end
    return 0 -- pure nearest eligible enemy; configured ranks are inactive
end

local function breed_of(unit)
    local extension = unit and ScriptUnit.has_extension(unit, "unit_data_system")
    return extension and extension:breed()
end

function Priorities.rescue_target(owner)
    local owner_data = owner and ScriptUnit.has_extension(owner, "unit_data_system")
    local disabled = owner_data and owner_data:read_component("disabled_character_state")
    if not disabled or not disabled.is_disabled then return nil end
    local kind = disabled.disabling_type
    if kind ~= "pounced" and kind ~= "mutant_charged" then return nil end
    local target = disabled.disabling_unit
    if not target or not HEALTH_ALIVE[target] then return nil end
    local breed = breed_of(target)
    local name = breed and breed.name
    if kind == "pounced" and (name == "chaos_hound" or name == "chaos_armored_hound"
        or name == "chaos_hound_mutator") then return target end
    if kind == "mutant_charged" and (name == "cultist_mutant"
        or name == "cultist_mutant_mutator") then return target end
    return nil
end

local function available_for_dog(dog, target, breed)
    local pounce = breed.companion_pounce_setting
    if not pounce or pounce.ignore_target_selection then return false end
    local token = pounce.required_token
    if not token then return true end
    local extension = ScriptUnit.has_extension(target, "token_system")
    return not extension or extension:is_token_free_or_mine(dog, token.name)
        or not token.free_target_on_assigned_token
end

local function visible_to_owner(owner, target, require_confirmed)
    -- Enemy perception is server-authoritative and is often absent on an
    -- online client. Use the client's level physics instead. Fail open if a
    -- transition temporarily withholds the world/component so targeting can
    -- never be disabled merely because visibility could not be evaluated.
    -- Dog automation requires confirmation: an unavailable world is not
    -- permission to send the dog through geometry or across the level.
    local ok, visible = pcall(function()
        local world_manager = Managers and Managers.world
        if not target or not world_manager or not world_manager:has_world("level_world") then
            return not require_confirmed
        end
        local world = world_manager:world("level_world")
        local physics_world = world and World.physics_world(world)
        local owner_data = ScriptUnit.has_extension(owner, "unit_data_system")
        local first_person = owner_data and owner_data:read_component("first_person")
        local from = first_person and first_person.position or Unit.world_position(owner, 1)
        local target_node = Unit.has_node(target, "j_spine") and Unit.node(target, "j_spine") or 1
        local to = Unit.world_position(target, target_node)
        if not physics_world or not from or not to then return not require_confirmed end
        local offset = to - from
        local distance = Vector3.length(offset)
        if distance < 0.01 then return true end
        local hit = PhysicsWorld.raycast(physics_world, from, Vector3.normalize(offset), distance,
            "all", "types", "both", "collision_filter", "filter_minion_line_of_sight_check")
        return not hit
    end)
    return (not ok and not require_confirmed) or visible == true
end

local function dog_max_distance(owner)
    local talents = ScriptUnit.has_extension(owner, "talent_system")
    if talents and talents:has_special_rule("adamant_companion_ranged_focus") then return 45 end
    return 30
end

local function dog_actionable(owner, target, owner_position, max_distance)
    local position = target and HEALTH_ALIVE[target] and Unit.world_position(target, 1)
    return position and Vector3.distance_squared(owner_position, position) <= max_distance * max_distance
        and visible_to_owner(owner, target, true)
end

local function set_target_data(unit, target, perception, los)
    local companion_position = Unit.world_position(unit, 1)
    local target_position = Unit.world_position(target, 1)
    if not companion_position or not target_position then return end
    perception.has_line_of_sight = los[target]
    perception.target_distance = math.sqrt(Vector3.distance_squared(companion_position, target_position))
    perception.target_distance_z = math.abs(companion_position.z - target_position.z)
    local MinionMovement = require("scripts/utilities/minion_movement")
    perception.target_speed_away = MinionMovement.target_speed_away(unit, target)
end

-- Share the same client-side visibility and breed checks with Focus Target.
Priorities.breed_of = breed_of
Priorities.visible_to_owner = visible_to_owner

local function skull_near_next_shot(companion)
    -- The server publishes this progress for the skull's charging effect.
    -- A slow shot follows the native 3-3.25 second cooldown; send the order
    -- during its final quarter so the RPC can arrive before the shot.
    local ok, progress = pcall(function()
        local state = Managers and Managers.state
        local session = state and state.game_session and state.game_session:game_session()
        local id = state and state.unit_spawner and state.unit_spawner:game_object_id(companion)
        if session and id and GameSession.game_object_exists(session, id) then
            return GameSession.game_object_field(session, id, "shooting_cooldown_percent")
        end
    end)
    return ok and type(progress) == "number" and progress >= 0.75 and progress < 1
end

function Priorities.install(mod)
    local MinionPerceptionExtension = require("scripts/extension_systems/perception/minion_perception_extension")
    local SmartTagSystem = require("scripts/extension_systems/smart_tag/smart_tag_system")
    local native_tag_allowed,native_check_found = Priorities.create_tag_validator(SmartTagSystem)
    if mod.info then
        mod:info("Companion tag eligibility: native aim check %s; dog automatic acquisition uses30/45m and confirmed LOS; accepted marks retain their target.",
            native_check_found and "available" or "unavailable (native requests still validate)")
    end
    -- DMF retains previously initialized settings when widget defaults change.
    if mod:get("companion_broad_defaults_migrated") ~= true then
        for _, family in ipairs({"dog", "skull"}) do
            mod:set(family .. "_auto_target", false)
            for i = 1, 10 do mod:set(family .. "_rank_" .. i, defaults[i]) end
        end
        mod:set("companion_broad_defaults_migrated", true)
    end
    -- Upgrade only untouched four-category presets. Keep each companion's
    -- enabled state and any priorities the player has already customized.
    if mod:get("companion_seven_defaults_migrated") ~= true then
        for _, family in ipairs({"dog", "skull"}) do
            local unchanged = true
            for i = 1, 10 do
                if (mod:get(family .. "_rank_" .. i) or previous_defaults[i]) ~= previous_defaults[i] then
                    unchanged = false
                    break
                end
            end
            if unchanged then
                for i = 1, 10 do mod:set(family .. "_rank_" .. i, defaults[i]) end
            end
        end
        mod:set("companion_seven_defaults_migrated", true)
    end
    local config = {dog = Priorities.read_settings(mod, "dog"), skull = Priorities.read_settings(mod, "skull")}
    local next_scan_t, last_request_t, pending_until, manual_block_until = 0, -math.huge, 0, 0
    local last_rescue_request_t = -math.huge
    local auto_target, pending_target, seen_auto_tag, last_companion, auto_tag_id, last_owner
    local manual_tag_id
    local released_auto_tag_id
    local dog_locked_target
    local skull_locked_target
    local tag_output = {unit_threat_companion = {}}
    function Priorities.refresh()
        config.dog = Priorities.read_settings(mod, "dog")
        config.skull = Priorities.read_settings(mod, "skull")
        if not config.skull.closest_mode then skull_locked_target = nil end
    end
    function Priorities.clear()
        next_scan_t, last_request_t, pending_until, manual_block_until = 0, -math.huge, 0, 0
        last_rescue_request_t = -math.huge
        auto_target, pending_target, seen_auto_tag, last_companion = nil, nil, nil, nil
        dog_locked_target = nil
        skull_locked_target = nil
        auto_tag_id, last_owner, manual_tag_id = nil, nil, nil
        released_auto_tag_id = nil
    end
    -- A tag vanishing is not proof that the player canceled it: target death can
    -- remove the tag before the client's alive flag updates. Only a real local
    -- cancellation should pause automatic marking.
    function Priorities.on_cancel_tag(tag_id, remover_unit, external_removal)
        if (auto_tag_id and tag_id == auto_tag_id
            or dog_locked_target and manual_tag_id and tag_id == manual_tag_id)
            and remover_unit == last_owner
            and not external_removal and Managers.time and Managers.time:has_timer("gameplay") then
            manual_block_until = Managers.time:time("gameplay") + 15
            local dog_order = dog_locked_target ~= nil
            dog_locked_target = nil -- an explicit local cancellation releases the lock
            if dog_order or skull_locked_target then
                released_auto_tag_id = tag_id
                auto_target, pending_target, seen_auto_tag, auto_tag_id = nil, nil, nil, nil
                pending_until, last_request_t = 0, -math.huge
                if dog_order then manual_tag_id = nil end
            end
            skull_locked_target = nil
        end
    end
    -- Companion AI runs on the server in online missions. Native companion tags are
    -- sent through the game's existing RPC path, so the client's ranked choice reaches it.
    function Priorities.update()
        -- Retain issued-command ownership long enough to release it when its
        -- automatic switch is turned off, including a delayed online ack.
        if not config.dog.enabled and not config.skull.enabled
            and not auto_target and not pending_target then return end
        if not mod:is_enabled() or not Managers.state or not Managers.state.extension
            or not Managers.time or not Managers.time:has_timer("gameplay") then return end
        local mode = Managers.state.game_mode
        local mode_name = mode and mode:game_mode_name()
        if not mode_name or mode_name == "hub" or mode_name == "hub_singleplay"
            or mode_name == "prologue_hub" then return end
        local t = Managers.time:time("gameplay")
        if not t or t < next_scan_t then return end
        next_scan_t = t + 0.1
        local player = Managers.player and Managers.player:local_player_safe(1)
        local owner = player and player.player_unit
        if not owner or not HEALTH_ALIVE[owner] then return end
        local spawner = ScriptUnit.has_extension(owner, "companion_spawner_system")
        local companions = spawner and spawner:companion_units()
        local companion = companions and companions[1]
        if not companion or not ALIVE[companion] then return end
        if companion ~= last_companion then
            Priorities.clear()
            last_companion = companion
        end
        last_owner = owner
        local companion_breed = breed_of(companion)
        local family = companion_breed and (companion_breed.name == "companion_dog" and "dog"
            or companion_breed.name == "companion_servo_skull" and "skull")
        local settings = family and config[family]
        if not settings then return end
        local skull_nearest = family == "skull" and settings.closest_mode
        local systems = Managers.state.extension
        local tag_system = systems:system("smart_tag_system")
        local side_system = systems:system("side_system")
        local side = side_system and side_system.side_by_unit[owner]
        local enemies = side and side.enemy_units_lookup
        local owner_position = Unit.world_position(owner, 1)
        if not tag_system or not enemies or not owner_position then return end
        local max_distance = family == "dog" and dog_max_distance(owner) or math.huge
        -- The HUD uses this native target for a manual Mark press. Its local
        -- aim sweep can disagree with the server predicate when run again from
        -- mod.update, especially on small moving enemies. Let the server make
        -- the final decision for that exact HUD target.
        local aimed_unit
        if family == "dog" then
            local targeting = ScriptUnit.has_extension(owner, "smart_targeting_system")
            if targeting and type(targeting.smart_tag_targeting_data) == "function" then
                -- Use the same fresh target that a manual Mark press obtains.
                -- Its cached 100 ms sample can miss a small moving enemy.
                if type(targeting.force_update_smart_tag_targets) == "function" then
                    pcall(targeting.force_update_smart_tag_targets, targeting)
                end
                local ok, data = pcall(targeting.smart_tag_targeting_data, targeting)
                if ok and type(data) == "table" then aimed_unit = data.unit end
            end
        end
        local function tag_allowed(target)
            return aimed_unit and target == aimed_unit
                or native_tag_allowed(tag_system, owner, target)
        end
        local tagged = tag_output.unit_threat_companion
        tagged.target_unit, tagged.tag = nil, nil
        tag_system:unit_tagged_by_player_unit(owner, "unit_threat_companion", nil, tag_output)
        local current_tag = tagged.target_unit
        local current_tag_id = tagged.tag and tagged.tag:id()
        -- Online cancellation is an RPC. Until its response arrives, the old
        -- automatic tag can remain in the client lookup. Do not adopt that
        -- same tag ID as a new manual command and lock the dog again.
        if released_auto_tag_id and current_tag_id == released_auto_tag_id then
            current_tag = nil
        elseif current_tag then
            released_auto_tag_id = nil
        end
        if not settings.enabled then
            if current_tag and (current_tag == auto_target or current_tag == pending_target) then
                if current_tag_id then
                    released_auto_tag_id = current_tag_id
                    tag_system:cancel_tag(current_tag_id, owner, true)
                end
            elseif not current_tag and pending_target and HEALTH_ALIVE[pending_target] then
                -- No new commands: wait for this request's native ack so it
                -- cannot become an unowned living mark after the switch is off.
                return
            end
            auto_target, pending_target, seen_auto_tag, auto_tag_id = nil, nil, nil, nil
            dog_locked_target = nil
            skull_locked_target = nil
            pending_until, last_request_t = 0, -math.huge
            return
        end
        local rescue = Priorities.rescue_target(owner)
        if rescue then
            -- A hound pin or mutant grab beats every configured rank and mark.
            -- Ignore ordinary request/pending cooldowns so help starts promptly.
            if current_tag ~= rescue and t - last_rescue_request_t >= 0.3 then
                local extension = ScriptUnit.has_extension(rescue, "smart_tag_system")
                if extension and extension:can_tag(owner, true) then
                    local template = family == "dog" and "enemy_companion_target"
                        or "servo_skull_enemy_companion_target"
                    tag_system:set_tag(template, owner, rescue, nil)
                    pending_target, pending_until, last_request_t = rescue, t + 0.6, t
                    last_rescue_request_t = t
                end
            end
            return
        end
        if family == "dog" and dog_locked_target and not HEALTH_ALIVE[dog_locked_target] then
            dog_locked_target = nil
            auto_target, pending_target, seen_auto_tag, auto_tag_id = nil, nil, nil, nil
            pending_until, last_request_t = 0, -math.huge
        end
        if skull_nearest and skull_locked_target and not HEALTH_ALIVE[skull_locked_target] then
            skull_locked_target = nil
            auto_target, pending_target, seen_auto_tag, auto_tag_id = nil, nil, nil, nil
            pending_until, last_request_t = 0, -math.huge
        end
        if current_tag and HEALTH_ALIVE[current_tag] then
            if current_tag == auto_target or current_tag == pending_target then
                auto_target, pending_target, seen_auto_tag = current_tag, nil, true
                auto_tag_id = tagged.tag and tagged.tag:id()
                manual_tag_id = nil
                pending_until = 0 -- native acknowledgement ends the pending RPC window
                if skull_nearest then skull_locked_target = current_tag end
            else
                -- Give each new manual mark a brief lead, without refreshing
                -- that delay every scan on an ordinary living trash target.
                auto_target, pending_target, auto_tag_id = nil, nil, nil
                skull_locked_target = nil -- a deliberate new mark overrides the old lock
                local id = tagged.tag and tagged.tag:id()
                if id ~= manual_tag_id then manual_block_until = t + 2 end
                manual_tag_id = id
                if family ~= "dog" then return end
            end
            if family == "dog" then
                -- Any accepted living dog mark owns the selection, including a
                -- manual trash target. Priority/nearest chooses only when empty.
                dog_locked_target = current_tag
            end
        elseif seen_auto_tag and auto_target and HEALTH_ALIVE[auto_target] then
            if family ~= "dog" and not skull_nearest then
                -- The server may have removed a dying target's mark first.
                auto_target, seen_auto_tag, auto_tag_id = nil, nil, nil
            end
        end
        -- A killed target must not keep the normal request cooldown or pending RPC
        -- window alive. Reacquire on this scan, including when it died before ack.
        if auto_target and not HEALTH_ALIVE[auto_target]
            or pending_target and not HEALTH_ALIVE[pending_target] then
            auto_target, pending_target, seen_auto_tag, auto_tag_id = nil, nil, nil, nil
            pending_until, last_request_t = 0, -math.huge
            if skull_nearest then skull_locked_target = nil end
        end
        if family == "dog" and dog_locked_target and HEALTH_ALIVE[dog_locked_target] then
            -- Acknowledgement ends retries. Reissuing an existing mark repeats
            -- its sound and command, even while the dog is pinning this enemy.
            -- Keep the selected enemy through lost aim/LOS/range and tag expiry.
            local board = BLACKBOARDS and BLACKBOARDS[companion]
            local pinned = board and board.pounce and board.pounce.pounce_target
            if not current_tag and not (pinned and HEALTH_ALIVE[pinned])
                and t >= manual_block_until and t >= pending_until
                and t - last_request_t >= 1
                and dog_actionable(owner, dog_locked_target, owner_position, max_distance) then
                local extension = ScriptUnit.has_extension(dog_locked_target, "smart_tag_system")
                if extension and extension:can_tag(owner, true) and tag_allowed(dog_locked_target) then
                    tag_system:set_tag("enemy_companion_target", owner, dog_locked_target, nil)
                    pending_target, pending_until, last_request_t = dog_locked_target, t + 0.6, t
                end
            end
            return
        end
        if family == "dog" then
            -- A host can observe an already-active pounce even if its marker
            -- disappeared before this mod first saw it. Clients retain the ack.
            local board = BLACKBOARDS and BLACKBOARDS[companion]
            local pinned = board and board.pounce and board.pounce.pounce_target
            if pinned and HEALTH_ALIVE[pinned] then dog_locked_target = pinned; return end
        end
        -- Automatic companion marks must remain actionable from the player's
        -- position. Release a stale automatic mark as soon as geometry blocks
        -- the target so a hidden elite cannot consume or suppress skull fire.
        -- Manual marks and rescue targets are handled above and remain authoritative.
        local owned_target = (family == "dog" or skull_nearest)
            and (auto_target or pending_target or skull_locked_target)
        if owned_target and HEALTH_ALIVE[owned_target]
            and not (family == "dog" and dog_actionable(owner, owned_target, owner_position, max_distance)
                or skull_nearest and visible_to_owner(owner, owned_target, true)) then
            -- Keep ownership during the pending RPC window so a delayed ack
            -- is identified as automatic and rejected on the next scan.
            if pending_target and not current_tag and t < pending_until then return end
            if auto_tag_id then
                released_auto_tag_id = auto_tag_id
                tag_system:cancel_tag(auto_tag_id, owner, true)
            end
            auto_target, pending_target, seen_auto_tag, auto_tag_id = nil, nil, nil, nil
            dog_locked_target = nil
            skull_locked_target = nil
            pending_until, last_request_t, current_tag = 0, -math.huge, nil
        elseif family ~= "dog" and not skull_nearest and auto_target and current_tag == auto_target
            and not visible_to_owner(owner, auto_target) then
            if auto_tag_id then tag_system:cancel_tag(auto_tag_id, owner, true) end
            auto_target, pending_target, seen_auto_tag, auto_tag_id = nil, nil, nil, nil
            pending_until, last_request_t, current_tag = 0, -math.huge, nil
        end
        -- A charge-starved nearest skull needs no new command or boost refresh.
        -- Check after death/LOS release and manual handling, before any horde scan.
        local skull_charge_units
        if skull_nearest then
            local ability = ScriptUnit.has_extension(owner, "ability_system")
            skull_charge_units = Priorities.remaining_charge_units(ability, "combat_ability")
            if not skull_charge_units or skull_charge_units < 0.25 then return end
        end
        if t < manual_block_until or t < pending_until then return end
        -- New automatic dog orders use the selected search radius. Manual marks
        -- were handled above; skull priority range remains unchanged.
        -- A previously accepted automatic mark may now lie outside native aim
        -- or the selected mode's range. It must not outrank an actionable next
        -- choice. Keep it firing until there is a replacement; do not cancel a
        -- working mark merely because the player turned away.
        local current_actionable = auto_target and HEALTH_ALIVE[auto_target]
        if current_actionable then
            local position = Unit.world_position(auto_target,1)
            current_actionable = position
                and Vector3.distance_squared(owner_position,position) <= max_distance*max_distance
                and (skull_nearest and auto_target == skull_locked_target or tag_allowed(auto_target))
        end
        local best, best_rank, best_distance = nil, math.huge, math.huge
        local retained_skull = skull_nearest and skull_locked_target and HEALTH_ALIVE[skull_locked_target]
            and (current_tag == skull_locked_target or not current_tag)
        if retained_skull then
            -- Distance chooses once. Passing or turning toward a nearer enemy is
            -- not a new manual order and must not replace a living visible mark.
            best, best_rank = skull_locked_target, 0
            local position = Unit.world_position(best, 1)
            best_distance = position and Vector3.distance_squared(owner_position, position) or math.huge
        end
        if family == "dog" and aimed_unit and enemies[aimed_unit] and HEALTH_ALIVE[aimed_unit] then
            local breed = breed_of(aimed_unit)
            local extension = ScriptUnit.has_extension(aimed_unit, "smart_tag_system")
            local rank = Priorities.score(settings, breed, aimed_unit)
            if rank < math.huge and extension and extension:can_tag(owner, true)
                and dog_actionable(owner, aimed_unit, owner_position, max_distance) then
                best = aimed_unit
                best_rank = rank
                local position = Unit.world_position(aimed_unit, 1)
                best_distance = position and Vector3.distance_squared(owner_position, position) or math.huge
            end
        end
        -- Nearest mode must compare all candidates; a farther reticle target
        -- does not represent a manual command and cannot override distance.
        if not best or settings.closest_mode and not retained_skull then
            for enemy in pairs(enemies) do
                local position = HEALTH_ALIVE[enemy] and Unit.world_position(enemy, 1)
                local breed = position and breed_of(enemy)
                -- Token ownership is server AI state. Manual dog commands can
                -- target these enemies, so do not reject them in the client scan.
                if breed then
                    local distance = Vector3.distance_squared(owner_position, position)
                    if distance <= max_distance * max_distance then
                        local rank = Priorities.score(settings, breed, enemy)
                        if rank < math.huge and (rank < best_rank or rank == best_rank
                            and distance < best_distance) then
                            local extension = ScriptUnit.has_extension(enemy, "smart_tag_system")
                            if extension and extension:can_tag(owner, true)
                                and visible_to_owner(owner, enemy, family == "dog" or skull_nearest)
                                and tag_allowed(enemy) then
                                best, best_rank, best_distance = enemy, rank, distance
                            end
                        end
                    end
                end
            end
        end
        if not best then return end
        local sustain_skull = family == "skull" and best == current_tag and current_tag == auto_target
        if sustain_skull then
            -- The native rapid-fire buff lasts two seconds. A fresh companion
            -- order before it expires keeps firing and spends the normal charge.
            if t - last_request_t < 1.5 then return end
            local ability = ScriptUnit.has_extension(owner, "ability_system")
            local charge_units=skull_charge_units or Priorities.remaining_charge_units(ability,"combat_ability")
            if not charge_units or charge_units < 0.25 then
                return
            end
        else
            if best == current_tag or t - last_request_t < (family == "dog" and 0.45 or 1)
                and not (auto_target and not current_actionable) then return end
            local current_rank = auto_target and Priorities.score(settings, breed_of(auto_target), auto_target)
                or math.huge
            if current_actionable and not (retained_skull and not current_tag) then
                if best_rank > current_rank then return end
                if best_rank == current_rank then
                    local current_position = Unit.world_position(auto_target, 1)
                    if current_position and best_distance >= Vector3.distance_squared(owner_position, current_position) then
                        return
                    end
                end
            end
        end
        -- Retention itself needs geometry LOS, not renewed aim. A fresh native
        -- command still requires normal aim eligibility, including expiry repair.
        if retained_skull and not tag_allowed(best) then return end
        local tag_extension = ScriptUnit.has_extension(best, "smart_tag_system")
        if not tag_extension or not tag_extension:can_tag(owner, true) then return end
        if family == "skull" then
            local ability = ScriptUnit.has_extension(owner, "ability_system")
            local capacitance=skull_charge_units or Priorities.remaining_charge_units(ability,"combat_ability")
            if not capacitance or capacitance < 0.25
                and (skull_nearest or not skull_near_next_shot(companion)) then return end
        end
        local template = family == "dog" and "enemy_companion_target"
            or "servo_skull_enemy_companion_target"
        tag_system:set_tag(template, owner, best, nil)
        pending_target, pending_until, last_request_t = best, t + (family == "dog" and 0.4 or 0.6), t
    end
    mod:hook(MinionPerceptionExtension, "_update_target_selection", function(original, self, unit, side,
            target_units, perception, companion_breed, dt, t, force_new, force_config)
        local native = original(self, unit, side, target_units, perception, companion_breed,
            dt, t, force_new, force_config)
        local name = companion_breed and companion_breed.name
        local family = name == "companion_dog" and "dog"
            or name == "companion_servo_skull" and "skull" or nil
        if not family or not config[family].enabled or not native then return native end
        local player = Managers.player and Managers.player:local_player_safe(1)
        local board = BLACKBOARDS and BLACKBOARDS[unit]
        local owner = board and board.behavior and board.behavior.owner_unit
        if not player or owner ~= player.player_unit then return native end
        if family == "dog" and ((dog_locked_target and HEALTH_ALIVE[dog_locked_target])
            or (pending_target and HEALTH_ALIVE[pending_target])) then
            return native -- native command owns the dog until that marked enemy dies
        end
        if family == "skull" and config.skull.closest_mode
            and ((skull_locked_target and HEALTH_ALIVE[skull_locked_target])
                or (pending_target and HEALTH_ALIVE[pending_target])) then
            return native -- leave the accepted native skull order in control
        end
        local whistle = board.whistle
        if whistle and whistle.current_target and HEALTH_ALIVE[whistle.current_target] then return native end
        if perception.lock_target or (family == "dog" and board.pounce and board.pounce.pounce_target) then return native end
        local owner_data = ScriptUnit.has_extension(owner, "unit_data_system")
        local disabled = owner_data and owner_data:read_component("disabled_character_state")
        if disabled and disabled.disabling_unit and HEALTH_ALIVE[disabled.disabling_unit] then return native end
        local settings = config[family]
        local native_breed = breed_of(native)
        local native_rank = Priorities.score(settings, native_breed, native)
        local best, best_rank, best_distance = nil, native_rank, math.huge
        local owner_position = Unit.world_position(owner, 1)
        local los = self._line_of_sight_lookup
        if not owner_position or not los then return native end
        local native_position = HEALTH_ALIVE[native] and Unit.world_position(native, 1)
        if native_position then best_distance = Vector3.distance_squared(owner_position, native_position) end
        for i = 1, #target_units do
            local candidate = target_units[i]
            local breed = HEALTH_ALIVE[candidate] and breed_of(candidate)
            local position = Unit.world_position(candidate, 1)
            local target_board = BLACKBOARDS[candidate]
            local aggro = target_board and target_board.perception
            if breed and position and aggro and aggro.aggro_state == "aggroed" and los[candidate]
                and visible_to_owner(owner, candidate, family == "dog")
                and (family ~= "dog" and not (breed.companion_pounce_setting
                    and breed.companion_pounce_setting.ignore_target_selection)
                    or family == "dog" and available_for_dog(unit, candidate, breed)) then
                local distance = Vector3.distance_squared(owner_position, position)
                local max_distance = family == "skull" and math.huge or 20
                if family == "dog" then max_distance = dog_max_distance(owner) end
                if distance <= max_distance * max_distance then
                    local rank = Priorities.score(settings, breed, candidate)
                    if rank < best_rank or rank == best_rank and rank < math.huge
                        and distance < best_distance then
                        best, best_rank, best_distance = candidate, rank, distance
                    end
                end
            end
        end
        if best then
            if family == "dog" and board.pounce then board.pounce.use_fast_jump = false end
            set_target_data(unit, best, perception, los)
            return best
        end
        if native_breed and native_breed.tags and native_breed.tags.witch
            and not daemonhost_attacking(native) then return nil end
        if settings.ignore_bursters and native_breed and native_breed.name == "chaos_poxwalker_bomber" then
            return nil
        end
        return native
    end)
end

return Priorities
