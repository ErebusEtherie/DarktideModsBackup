-- Automatic Veteran Focus Target marks. Once chosen, a living target owns the
-- mark even if a higher priority enemy arrives or the target leaves sight.
local Focus = {}

Focus.defaults = {
    "monstrosities", "human_bosses", "crushers", "bulwarks",
    "maulers", "reapers", "disablers", "specialists",
    "snipers", "gunners", "shotgunners", "elites",
}

function Focus.rank(settings, priorities, breed, unit, closest_mode)
    if not breed then return math.huge end
    local tags = breed.tags or {}
    if tags.witch and not priorities.category_matches("attacking_daemonhosts", breed, unit) then
        return math.huge
    end
    if closest_mode then return 0 end
    for i = 1, #Focus.defaults do
        local choice = settings[i]
        local matches
        if choice == "specialists" then
            -- Keep the separate Snipers slot meaningful. Disablers already
            -- have their own earlier slot in the default order.
            matches = tags.special and not tags.disabler
                and breed.name ~= "renegade_sniper"
        else
            matches = priorities.category_matches(choice, breed, unit)
        end
        if matches then return i end
    end
    return math.huge
end

function Focus.install(mod, priorities)
    local native_tag_allowed = priorities.create_tag_validator(SmartTagSystem)
    local ranks = {}
    local enabled = false
    local closest_mode = false
    local next_scan_t, last_request_t, pending_until, manual_block_until = 0, -math.huge, 0, 0
    local owner, locked_target, pending_target, observed_tag_id, auto_tag_id
    local tag_output = {unit_threat_veteran = {}}

    function Focus.refresh()
        enabled = mod:get("focus_auto_target") == true
        closest_mode = mod:get("focus_priority_mode") == false
        for i = 1, #Focus.defaults do
            ranks[i] = mod:get("focus_rank_" .. i) or Focus.defaults[i]
        end
    end

    function Focus.clear()
        next_scan_t, last_request_t, pending_until, manual_block_until = 0, -math.huge, 0, 0
        owner, locked_target, pending_target, observed_tag_id, auto_tag_id = nil, nil, nil, nil, nil
    end

    -- A deliberate local cancel pauses automation. Expiry, target death and
    -- the server replacing an old tag during refresh do not count as cancels.
    function Focus.on_cancel_tag(tag_id, remover_unit, external_removal)
        if tag_id == observed_tag_id and remover_unit == owner and not external_removal
            and Managers.time and Managers.time:has_timer("gameplay") then
            manual_block_until = Managers.time:time("gameplay") + 15
            locked_target, pending_target, observed_tag_id, auto_tag_id = nil, nil, nil, nil
        end
    end

    function Focus.update()
        if not enabled or not mod:is_enabled() or not Managers.state or not Managers.state.extension
            or not Managers.time or not Managers.time:has_timer("gameplay") then
            Focus.clear()
            return
        end
        local mode = Managers.state.game_mode
        local mode_name = mode and mode:game_mode_name()
        if not mode_name or mode_name == "hub" or mode_name == "hub_singleplay"
            or mode_name == "prologue_hub" then return end
        local t = Managers.time:time("gameplay")
        if not t or t < next_scan_t then return end
        next_scan_t = t + 0.1

        local player = Managers.player and Managers.player:local_player_safe(1)
        local player_unit = player and player.player_unit
        if not player_unit or not HEALTH_ALIVE[player_unit] then return end
        if owner ~= player_unit then
            Focus.clear()
            owner = player_unit
        end
        local talents = ScriptUnit.has_extension(owner, "talent_system")
        if not talents or not talents:has_special_rule("veteran_improved_tag") then
            Focus.clear()
            next_scan_t=t+0.1
            return
        end
        local systems = Managers.state.extension
        local tag_system = systems:system("smart_tag_system")
        local side_system = systems:system("side_system")
        local side = side_system and side_system.side_by_unit[owner]
        local enemies = side and side.enemy_units_lookup
        if not tag_system or not enemies then return end

        local tagged = tag_output.unit_threat_veteran
        tagged.target_unit, tagged.tag = nil, nil
        tag_system:unit_tagged_by_player_unit(owner, "unit_threat_veteran", nil, tag_output)
        local current = tagged.target_unit
        if current and HEALTH_ALIVE[current] then
            observed_tag_id = tagged.tag and tagged.tag:id()
            if pending_target == current then
                locked_target, pending_target = current, nil
                auto_tag_id = observed_tag_id
            elseif current ~= locked_target then
                -- The player chose a target. Keep that mark until death too.
                locked_target, pending_target, auto_tag_id = current, nil, nil
            elseif auto_tag_id then
                auto_tag_id = observed_tag_id
            end
        else
            observed_tag_id = nil
        end

        if locked_target and not HEALTH_ALIVE[locked_target] then
            locked_target, pending_target, auto_tag_id = nil, nil, nil
            pending_until, last_request_t = 0, -math.huge
        end
        if pending_target and not HEALTH_ALIVE[pending_target] then
            pending_target, pending_until, last_request_t = nil, 0, -math.huge
        end
        if t < manual_block_until or t < pending_until then return end

        if locked_target then
            if current == locked_target and (not auto_tag_id or t - last_request_t < 23) then
                return
            end
            -- Native Focus Target tags expire after 25 seconds. Refresh the
            -- same living target shortly beforehand, or restore an expired tag.
            local extension = ScriptUnit.has_extension(locked_target, "smart_tag_system")
            if extension and extension:can_tag(owner, false)
                and native_tag_allowed(tag_system, owner, locked_target) then
                tag_system:set_tag("enemy_over_here_veteran", owner, locked_target, nil)
                pending_target, pending_until, last_request_t = locked_target, t + 0.6, t
            end
            return
        end
        if current and HEALTH_ALIVE[current] then return end

        local owner_position = Unit.world_position(owner, 1)
        if not owner_position then return end
        local best, best_rank, best_distance = nil, math.huge, math.huge
        for enemy in pairs(enemies) do
            local position = HEALTH_ALIVE[enemy] and Unit.world_position(enemy, 1)
            local breed = position and priorities.breed_of(enemy)
            local rank = Focus.rank(ranks, priorities, breed, enemy, closest_mode)
            if rank < math.huge then
                local distance = Vector3.distance_squared(owner_position, position)
                if rank < best_rank or rank == best_rank and distance < best_distance then
                    local extension = ScriptUnit.has_extension(enemy, "smart_tag_system")
                    if extension and extension:can_tag(owner, false)
                        and native_tag_allowed(tag_system, owner, enemy)
                        and priorities.visible_to_owner(owner, enemy) then
                        best, best_rank, best_distance = enemy, rank, distance
                    end
                end
            end
        end
        if not best then return end
        tag_system:set_tag("enemy_over_here_veteran", owner, best, nil)
        -- A request is not a mark. Wait for the server's tag before locking;
        -- rejected requests must not trap selection on one living enemy.
        pending_target, pending_until, last_request_t = best, t + 0.6, t
        auto_tag_id = nil
    end

    Focus.refresh()
end

return Focus
