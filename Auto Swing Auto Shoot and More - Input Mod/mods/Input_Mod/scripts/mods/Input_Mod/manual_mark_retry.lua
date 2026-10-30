-- Retry a deliberate HUD mark, never an automatically selected target.
-- Native contextual templates, aim checks and tag/resource validation remain in use.
local Retry = {}
local templates = {
    enemy_companion_target = {family="dog", marker="unit_threat_companion"},
    servo_skull_enemy_companion_target = {family="skull", marker="unit_threat_companion"},
    enemy_over_here_veteran = {family="focus", marker="unit_threat_veteran"},
}
function Retry.install(mod)
    local pending
    local tagged = {unit_threat_companion={}, unit_threat_veteran={}}
    local function now()
        local time = Managers and Managers.time
        return time and time:has_timer("gameplay") and time:time("gameplay")
    end
    local function owner()
        local player = Managers and Managers.player and Managers.player:local_player_safe(1)
        return player and player.player_unit
    end
    local function enabled(spec)
        return mod:is_enabled() and mod:get(spec.family.."_auto_target")==true
            and mod:get(spec.family.."_manual_retry_enabled")==true
    end
    local function contextual(target, player, alternate)
        local extension = ScriptUnit.has_extension(target, "smart_tag_system")
        local ok, template = pcall(function()
            return extension and extension:contextual_tag_template(player, alternate)
        end)
        if ok and template then return template.name, extension end
    end
    local function remember(target, alternate)
        -- A newer manual action supersedes an earlier pending command.
        pending = nil
        local player, t = owner(), now()
        if not target or not player or not t or not HEALTH_ALIVE[target] then return end
        local name = contextual(target, player, alternate)
        local spec = templates[name]
        if not spec or not enabled(spec) then return end
        if spec.family~="focus" and not alternate then return end
        pending = {owner=player, target=target, alternate=alternate, name=name, spec=spec,
            until_t=t+1.8, next_t=t+0.35, last_aim_t=t, attempts=0}
    end
    function Retry.clear() pending=nil end
    function Retry.on_cancel_tag(remover, external)
        if pending and remover==pending.owner and not external then pending=nil end
    end
    function Retry.update()
        if not pending then return end
        local t = now()
        if not t or pending.spec.family~="dog" and (t>pending.until_t or pending.attempts>=3)
            or not enabled(pending.spec)
            or owner()~=pending.owner or not HEALTH_ALIVE[pending.target]
            or not HEALTH_ALIVE[pending.owner] then pending=nil; return end
        local state = Managers.state
        local systems = state and state.extension
        local system = systems and systems:system("smart_tag_system")
        if not system then return end
        local result = tagged[pending.spec.marker]
        result.target_unit, result.tag = nil, nil
        system:unit_tagged_by_player_unit(pending.owner, pending.spec.marker, nil, tagged)
        if result.target_unit==pending.target
            or pending.spec.family=="dog" and result.target_unit and HEALTH_ALIVE[result.target_unit] then
            pending=nil; return
        end
        if t<pending.next_t then return end
        pending.next_t=t+0.35
        local targeting = ScriptUnit.has_extension(pending.owner, "smart_targeting_system")
        if not targeting then pending=nil; return end
        if type(targeting.force_update_smart_tag_targets)=="function" then
            pcall(targeting.force_update_smart_tag_targets, targeting)
        end
        local ok, data = pcall(targeting.smart_tag_targeting_data, targeting)
        if ok and data and data.unit==pending.target then
            pending.last_aim_t=t
            local name, extension = contextual(pending.target, pending.owner, pending.alternate)
            if name~=pending.name then pending=nil; return end
            if extension and extension:can_tag(pending.owner, pending.alternate) then
                system:set_tag(pending.name, pending.owner, pending.target, nil)
                pending.attempts=pending.attempts+1
            end
        elseif t-pending.last_aim_t>0.45 then pending=nil end
    end
    mod:hook_safe("HudElementSmartTagging", "_trigger_smart_tag_unit_contextual",
        function(_, target, alternate) remember(target, alternate) end)
    mod:hook_safe("HudElementSmartTagging", "_trigger_smart_tag_interaction",
        function(_, _, target, override)
            -- A normal interaction cancels an existing mark; only companion
            -- orders create a fresh manual enemy command through this path.
            if override=="companion_order" or override==true then remember(target, override)
            else pending=nil end
        end)
end
return Retry
