local DaemonhostLook = {}

function DaemonhostLook.install(mod, priorities)
    local SmartTagSystem = require("scripts/extension_systems/smart_tag/smart_tag_system")
    local enabled = mod:get("daemonhost_auto_look") ~= false
    local next_scan_t, last_request_t, requested_unit = 0, -math.huge, nil

    function DaemonhostLook.refresh()
        enabled = mod:get("daemonhost_auto_look") ~= false
    end

    function DaemonhostLook.clear()
        next_scan_t, last_request_t, requested_unit = 0, -math.huge, nil
    end

    local function dormant_daemonhost(target)
        if not target or not HEALTH_ALIVE[target] then return false end
        local breed = priorities.breed_of(target)
        return breed and breed.tags and breed.tags.witch
            and not priorities.daemonhost_attacking(target)
    end

    -- An unaggroed Daemonhost must never receive a companion command, even
    -- from a manual double mark. Focus Target's attack marker becomes the
    -- game's ordinary enemy mark, whose passive Daemonhost visual is the eye.
    mod:hook(SmartTagSystem, "set_tag", function(original, self, template, tagger, target, location)
        if dormant_daemonhost(target) then
            if template == "enemy_companion_target"
                or template == "servo_skull_enemy_companion_target" then return end
            if template == "enemy_over_here_veteran" then template = "enemy_over_here" end
        end
        return original(self, template, tagger, target, location)
    end)

    function DaemonhostLook.update()
        if not enabled or not mod:is_enabled() or not Managers.state
            or not Managers.state.extension or not Managers.time
            or not Managers.time:has_timer("gameplay") then return end
        local mode = Managers.state.game_mode
        local name = mode and mode:game_mode_name()
        if not name or name == "hub" or name == "hub_singleplay"
            or name == "prologue_hub" then return end
        local t = Managers.time:time("gameplay")
        if not t or t < next_scan_t then return end
        next_scan_t = t + 0.1
        local player = Managers.player and Managers.player:local_player_safe(1)
        local owner = player and player.player_unit
        if not owner or not HEALTH_ALIVE[owner] then return end
        local targeting = ScriptUnit.has_extension(owner, "smart_targeting_system")
        if not targeting or type(targeting.smart_tag_targeting_data) ~= "function" then return end
        local ok, data = pcall(targeting.smart_tag_targeting_data, targeting)
        local target = ok and type(data) == "table" and data.unit
        if not dormant_daemonhost(target) then return end
        local extension = ScriptUnit.has_extension(target, "smart_tag_system")
        if not extension or extension:tag_id() or not extension:can_tag(owner, false) then return end
        if requested_unit == target and t - last_request_t < 1 then return end
        local system = Managers.state.extension:system("smart_tag_system")
        if not system then return end
        -- Native server validation still decides whether this precise gaze is
        -- close enough. Retry while the player keeps looking if it rejects it.
        system:set_tag("enemy_over_here", owner, target, nil)
        requested_unit, last_request_t = target, t
    end
end

return DaemonhostLook
