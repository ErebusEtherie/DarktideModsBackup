local mod = get_mod("for_the_emperor_sometimes")
local Breed = require("scripts/utilities/breed")
local ActionUtility = require("scripts/extension_systems/weapon/actions/utilities/action_utility")
local InteractionSettings = require("scripts/settings/interaction/interaction_settings")
local PlayerUnitStatus = require("scripts/utilities/attack/player_unit_status")
local Vo = require("scripts/utilities/vo")
local VoQueryConstants = require("scripts/settings/dialogue/vo_query_constants")

local REPLY_TYPES = {
    com_wheel_vo_for_the_emperor = { setting = "reply_emperor_chance", distance_squared = 225 },
    com_wheel_vo_thank_you = { setting = "reply_thanks_chance", distance_squared = 25 },
}

local PRIORITY = { reply_emperor_chance = 15, reply_thanks_chance = 14, last_standing_chance = 13, boss_encounter_chance = 12, horde_chance = 11, rescued_chance = 10, boss_chance = 9, assist_chance = 8, teammate_down_chance = 7, elevator_chance = 6, deployable_chance = 5, grenade_chance = 4, stimm_chance = 3, ability_chance = 2, killstreak_chance = 1, mission_join_chance = 0 }
local RESCUE_TYPES = { revive = true, rescue = true, remove_net = true, pull_up = true }
local HORDE_WARNINGS = {
    ["wwise/events/minions/play_signal_horde_poxwalkers_2d"] = true,
    ["wwise/events/minions/play_minion_horde_poxwalker_ambush_2d"] = true,
}
local MISSION_MODES = { coop_complete_objective = true, expedition = true, survival = true }
local PAIRED_SHOUTS = { adamant = true, ogryn = true, psyker = true, veteran = true, zealot = true }

local function is_gameplay_state()
    local manager = Managers.ui
    return manager and not rawget(manager, "__deleted") and manager:get_current_state_name() == "StateGameplay" or false
end

local settings = {}
local TEAMMATE_CHECK_INTERVAL = 0.5
local clock, next_voice_at = 0, 0
local mission_join_pending
local teammate_check_elapsed = TEAMMATE_CHECK_INTERVAL
local gameplay = is_gameplay_state()
local watched_unit, candidate, last_ability_at
local awaiting_voice, pending_cheer
local candidate_reply, pending_reply
local shout_request
local manual_request
local manual_confirmation_until = 0
local voice_request_serial = 0
local voice_confirmation_available = false
local streak_start, streak_used
local priority_kills = 0
local event_manager
local recovery
local had_standing_teammates = false
local hooked_targets = {}

local function hook_require(path, callback)
    mod:hook_require(path, function(class)
        local key = class or path
        if hooked_targets[key] then return end
        hooked_targets[key] = true
        callback(class)
    end)
end

local function weak_keys()
    return setmetatable({}, { __mode = "k" })
end

local dead_targets, recent_assists, used_syringes, recent_downs, last_teammate_states =
    weak_keys(), weak_keys(), weak_keys(), weak_keys(), weak_keys()

local function clear_streak()
    streak_start, streak_used = nil, false
    priority_kills = 0
end

local function reset(keep_recovery_unit)
    if recovery and recovery.unit ~= keep_recovery_unit then
        recovery = nil
    end
    manual_request = nil
    manual_confirmation_until = 0
    candidate_reply, pending_reply = nil, nil
    awaiting_voice, pending_cheer, shout_request = nil, nil, nil
    watched_unit, candidate, last_ability_at = nil, nil, nil
    next_voice_at = 0
    teammate_check_elapsed = TEAMMATE_CHECK_INTERVAL
    had_standing_teammates = false
    dead_targets, recent_assists, used_syringes, recent_downs, last_teammate_states =
        weak_keys(), weak_keys(), weak_keys(), weak_keys(), weak_keys()
    clear_streak()
end

local function refresh_settings()
    candidate_reply, pending_reply = nil, nil
    recovery = nil
    for key in pairs(PRIORITY) do settings[key] = mod:get(key) end
    if settings.mission_join_chance <= 0 then mission_join_pending = nil end
    settings.cooldown = mod:get("cooldown")
    settings.emperor_preference_chance = mod:get("emperor_preference_chance")
    last_teammate_states = weak_keys()
    had_standing_teammates = false
    teammate_check_elapsed = TEAMMATE_CHECK_INTERVAL
    candidate = nil
    awaiting_voice, pending_cheer, shout_request = nil, nil, nil
    clear_streak()
end

refresh_settings()
function mod.on_setting_changed(setting_id)
    if setting_id == "emperor_preference_chance" or setting_id == "cooldown" then
        settings[setting_id] = mod:get(setting_id)
    elseif setting_id ~= "keybind_emperor" then
        refresh_settings()
    end
end
mod.on_settings_reset = refresh_settings

local function local_unit()
    if not gameplay then
        return nil
    end
    local manager = Managers.player
    local player = manager and manager:local_player_safe(1)
    local unit = player and player.player_unit
    local mode = Managers.state and Managers.state.game_mode
    local mode_name = mode and mode:game_mode_name()
    if not unit or not ALIVE[unit] or not mode or not MISSION_MODES[mode_name] then
        if watched_unit or recovery then reset() end
        return nil
    end
    local data = ScriptUnit.has_extension(unit, "unit_data_system")
    local health = ScriptUnit.has_extension(unit, "health_system")
    local state = data and data:read_component("character_state")
    if not state or not health or not health:is_alive() or state.state_name == "dead" then
        if watched_unit or recovery then reset() end
        return nil
    end
    if state.state_name == "hogtied" then
        if watched_unit then reset(unit) end
        if recovery and recovery.unit ~= unit then recovery = nil end
        return nil
    end
    if unit ~= watched_unit then
        reset(unit)
        watched_unit = unit
    end
    if PlayerUnitStatus.is_disabled(state) or state.state_name == "ledge_hanging_pull_up" or
        state.state_name == "ledge_hanging_falling" then
        candidate = nil
        candidate_reply, pending_reply = nil, nil
        awaiting_voice = nil
        clear_streak()
        return nil
    end
    return unit
end

local function offer(kind, reply)
    if awaiting_voice or pending_cheer or pending_reply or settings[kind] <= 0 then
        return
    end
    if clock < next_voice_at then
        return
    end
    if not candidate or PRIORITY[kind] > PRIORITY[candidate] then
        candidate = kind
        candidate_reply = reply
    end
end

hook_require("scripts/extension_systems/interaction/player_interactee_extension", function(class)
    mod:hook_safe(class, "started", function(self, interactor)
        if not gameplay or settings.rescued_chance <= 0 then return end
        local player = Managers.player and Managers.player:local_player_safe(1)
        if not player or self._unit ~= player.player_unit then
            return
        end
        recovery = nil
        local mode = Managers.state and Managers.state.game_mode
        local spawn = Managers.state and Managers.state.player_unit_spawn
        if not mode or not MISSION_MODES[mode:game_mode_name()] or not interactor or
            interactor == self._unit or not spawn or not spawn:owner(interactor) then return end
        local kind = self:interaction_type()
        if RESCUE_TYPES[kind] then
            recovery = { unit = self._unit, interactor = interactor }
        end
    end)
    mod:hook_safe(class, "stopped", function(self, result, interactor)
        local item = recovery
        if not item or item.unit ~= self._unit or item.succeeded then return end
        if result ~= InteractionSettings.results.success or interactor ~= item.interactor or
            clock < next_voice_at or awaiting_voice or pending_cheer then
            recovery = nil
            return
        end
        item.succeeded = true
    end)
end)

hook_require("scripts/extension_systems/moveable_platform/moveable_platform_extension", function(class)
    local function current_direction(self)
        return self._story_direction
    end
    local function report_arrival(self, previous)
        if (previous ~= "forward" and previous ~= "backward") or self._story_direction ~= "none" then return end
        local unit = local_unit()
        if unit and self._passenger_units and self._passenger_units[unit] then offer("elevator_chance") end
    end
    local function direction_changed(func, self, direction)
        if not gameplay or settings.elevator_chance <= 0 then return func(self, direction) end
        local ok, previous = pcall(current_direction, self)
        local result = func(self, direction)
        if ok then pcall(report_arrival, self, previous) end
        return result
    end
    mod:hook(class, "set_direction_husk", direction_changed)
    mod:hook(class, "_set_direction", direction_changed)
end)

local function horde_warning(event_name)
    if not gameplay or settings.horde_chance <= 0 or not HORDE_WARNINGS[event_name] then return end
    local unit = local_unit()
    if not unit then return end
    offer("horde_chance")
end

hook_require("scripts/extension_systems/fx/fx_system", function(class)
    mod:hook_safe(class, "rpc_trigger_wwise_event", function(self, channel_id, event_id)
        if not gameplay or settings.horde_chance <= 0 then return end
        horde_warning(NetworkLookup.sound_events[event_id])
    end)
    mod:hook_safe(class, "rpc_trigger_2d_wwise_event", function(self, channel_id, event_id)
        if not gameplay or settings.horde_chance <= 0 then return end
        horde_warning(NetworkLookup.sound_events_2d[event_id])
    end)
end)

local function send_voice(unit)
    if awaiting_voice and clock < manual_confirmation_until then
        awaiting_voice.manual_overlap = true
    end
    voice_request_serial = voice_request_serial + 1
    shout_request = { unit = unit, expires_at = clock + 1, serial = voice_request_serial }
    local ok = pcall(Vo.on_demand_vo_event, unit, VoQueryConstants.concepts.on_demand_com_wheel,
        VoQueryConstants.trigger_ids.com_wheel_vo_for_the_emperor)
    if not ok then
        awaiting_voice = nil
        shout_request = nil
    end
    return ok
end

local function observe_reply(extension, event, event_id)
    if not gameplay or awaiting_voice or pending_cheer or pending_reply or clock < next_voice_at then return end
    if settings.reply_emperor_chance <= 0 and settings.reply_thanks_chance <= 0 then return end
    if event.type ~= "vorbis_external" or type(event_id) ~= "number" or event_id <= 0 then return end
    local sound = event.sound_event
    local name = type(sound) == "string" and sound:match("__(com_wheel_vo_[%w_]+)_%d+$")
    local rule = name and REPLY_TYPES[name]
    if not rule or settings[rule.setting] <= 0 then return end
    local unit = local_unit()
    local speaker = extension:get_unit()
    if not unit or not speaker or speaker == unit or not ALIVE[speaker] then return end
    local state = Managers.state
    local spawn = state.player_unit_spawn
    if not spawn or not spawn:owner(speaker) then return end
    local side_system = state.extension and state.extension:system("side_system")
    local sides = side_system and side_system.side_by_unit
    if not sides or not sides[unit] or sides[speaker] ~= sides[unit] then return end
    if Vector3.distance_squared(Unit.world_position(unit, 1), Unit.world_position(speaker, 1)) > rule.distance_squared then return end
    local choice = extension._vo_choice and extension._vo_choice[name]
    local sounds = choice and choice.sound_events
    local durations = choice and choice.sound_events_duration
    if not sounds or not durations then return end
    for i = 1, #sounds do
        if sounds[i] == sound then
            local duration = durations[i]
            if type(duration) ~= "number" or duration <= 0 or duration ~= duration or duration == math.huge then return end
            offer(rule.setting, {
                extension = extension, speaker = speaker, event_id = event_id,
                reply_at = clock + duration,
            })
            return
        end
    end
end

local function cancel_reply(extension)
    local reply = pending_reply or candidate_reply
    if reply and reply.extension == extension and clock < reply.reply_at then
        reply.cancelled = true
    end
end

hook_require("scripts/extension_systems/dialogue/dialogue_system", function(class)
    if type(class._interrupt_dialogue_event_implementation) == "function" then
        mod:hook(class, "_interrupt_dialogue_event_implementation", function(func, self, unit, ...)
            local reply = pending_reply or candidate_reply
            if reply and reply.speaker == unit then pcall(cancel_reply, reply.extension) end
            return func(self, unit, ...)
        end)
    end
end)

local function begin_cheer(unit)
    local dialogue = ScriptUnit.has_extension(unit, "dialogue_system")
    local speaking = dialogue and dialogue:is_currently_playing_dialogue()
    if speaking then
        pending_cheer = { unit = unit, attempts = 1, check_at = clock + 1 }
        return
    end
    pending_cheer = nil
    awaiting_voice = { unit = unit, retry_at = clock + 1, expires_at = clock + 2, attempts = 1 }
    send_voice(unit)
end

local function update_reply(unit)
    local reply = pending_reply
    if reply.cancelled or not ALIVE[reply.speaker] or clock < next_voice_at then
        pending_reply = nil
        return
    end
    if clock < reply.reply_at then return end
    pending_reply = nil
    begin_cheer(unit)
end

local function report_teammate_down(target)
    if settings.teammate_down_chance <= 0 then return end
    local previous = recent_downs[target]
    if previous and clock - previous < 2 then return end
    recent_downs[target] = clock
    offer("teammate_down_chance")
end

local function check_teammates(unit, downed_unit)
    local check_down = settings.teammate_down_chance > 0
    local check_standing = settings.last_standing_chance > 0
    if not check_down and not check_standing then return end
    local manager = Managers.player
    local players = manager and manager.players and manager:players()
    if not players then return end
    local total, standing = 0, 0
    for _, player in pairs(players) do
        local target = player.player_unit
        if target ~= unit then
            total = total + 1
            if target and ALIVE[target] then
                local data = ScriptUnit.has_extension(target, "unit_data_system")
                local state = data and data.read_component and data:read_component("character_state")
                local state_name = state and state.state_name
                if check_down then
                    local previous = last_teammate_states[target]
                    if state_name ~= previous then
                        last_teammate_states[target] = state_name
                        if previous and previous ~= "knocked_down" and state_name == "knocked_down" then
                            report_teammate_down(target)
                        end
                    end
                end
                if check_standing and target ~= downed_unit then
                    local health = ScriptUnit.has_extension(target, "health_system")
                    if (not health or health:is_alive()) and state and
                        not PlayerUnitStatus.is_disabled(state) and state_name ~= "dead" and
                        state_name ~= "ledge_hanging_pull_up" and state_name ~= "ledge_hanging_falling" then
                        standing = standing + 1
                    end
                end
            end
        end
    end
    if check_standing and total > 0 then
        if standing > 0 then
            had_standing_teammates = true
        elseif had_standing_teammates then
            had_standing_teammates = false
            offer("last_standing_chance")
        end
    end
end

local function teammate_knocked_down(self, unit)
    if settings.teammate_down_chance <= 0 and settings.last_standing_chance <= 0 then return end
    local target = unit or (self and self._unit)
    local current_unit = local_unit()
    if not current_unit or not target or target == current_unit or not ALIVE[target] then return end
    local spawn = Managers.state.player_unit_spawn
    if not spawn or not spawn:owner(target) then return end
    report_teammate_down(target)
    if settings.last_standing_chance > 0 then check_teammates(current_unit, target) end
end

hook_require("scripts/extension_systems/character_state_machine/character_states/player_character_state_knocked_down", function(class)
    mod:hook_safe(class, "on_enter", teammate_knocked_down)
end)

local function unregister_event_listeners()
    local manager = event_manager
    event_manager = nil
    if not manager or rawget(manager, "__deleted") then return end
    manager:unregister(mod, "event_combat_feed_kill")
    manager:unregister(mod, "boss_encounter_start")
    manager:unregister(mod, "left_safe_zone")
end

local function sync_event_listeners()
    local manager = gameplay and Managers.event or nil
    if manager and rawget(manager, "__deleted") then manager = nil end
    if manager == event_manager then return end
    unregister_event_listeners()
    event_manager = manager
    if manager then
        manager:register(mod, "event_combat_feed_kill", "on_combat_feed_kill")
        manager:register(mod, "boss_encounter_start", "on_boss_encounter_start")
        manager:register(mod, "left_safe_zone", "on_left_safe_zone")
    end
end

hook_require("scripts/managers/event/event_manager", function(class)
    mod:hook(class, "destroy", function(func, self, ...)
        if self == event_manager then unregister_event_listeners() end
        return func(self, ...)
    end)
end)

hook_require("scripts/game_states/game/gameplay_sub_states/gameplay_state_run", function(class)
    mod:hook_safe(class, "on_enter", function()
        local mode = Managers.state and Managers.state.game_mode
        local mode_name = mode and mode:game_mode_name()
        mission_join_pending = gameplay and settings.mission_join_chance > 0
            and MISSION_MODES[mode_name] and {} or nil
    end)
end)

local function update_mission_join(unit)
    local pending = mission_join_pending
    if not pending then return end
    if settings.mission_join_chance <= 0 then
        mission_join_pending = nil
        return
    end
    if not unit then
        pending.unit, pending.ready_at = nil, nil
        local player = Managers.player and Managers.player:local_player_safe(1)
        local current = player and player.player_unit
        if current then
            if not ALIVE[current] then
                mission_join_pending = nil
                return
            end
            local data = ScriptUnit.has_extension(current, "unit_data_system")
            local health = ScriptUnit.has_extension(current, "health_system")
            local state = data and data:read_component("character_state")
            if (health and not health:is_alive()) or (state and (state.state_name == "dead"
                or state.state_name == "hogtied" or PlayerUnitStatus.is_disabled(state))) then
                mission_join_pending = nil
            end
        end
        return
    end
    local state = Managers.state
    local spawner = state and state.unit_spawner
    local camera = state and state.camera
    local cinematic = state and state.cinematic
    if not spawner or not spawner:fully_hot_join_synced()
        or not camera or not camera:has_proper_3d_camera()
        or not ScriptUnit.has_extension(unit, "dialogue_system") or not cinematic
        or not cinematic:mission_intro_played() or cinematic:is_playing()
        or cinematic:has_queued_stories() then
        pending.unit, pending.ready_at = nil, nil
        return
    end
    if pending.unit ~= unit then
        pending.unit = unit
        pending.ready_at = clock + 2
        return
    end
    if clock < pending.ready_at then return end
    mission_join_pending = nil
    offer("mission_join_chance")
end

function mod.update(dt)
    sync_event_listeners()
    clock = clock + dt
    if manual_request and clock > manual_request.expires_at then manual_request = nil end
    local unit = local_unit()
    if mission_join_pending then update_mission_join(unit) end
    if not unit then
        candidate_reply, pending_reply = nil, nil
        awaiting_voice = nil
        pending_cheer = nil
        shout_request = nil
        return
    end
    if recovery and recovery.succeeded then
        local target = recovery.unit
        recovery = nil
        if target == unit then offer("rescued_chance") end
    end
    teammate_check_elapsed = teammate_check_elapsed + dt
    if teammate_check_elapsed >= TEAMMATE_CHECK_INTERVAL then
        teammate_check_elapsed = 0
        check_teammates(unit)
    end
    local kind = candidate
    local reply = candidate_reply
    candidate = nil
    candidate_reply = nil
    if awaiting_voice then
        local item = awaiting_voice
        if clock >= item.expires_at then
            awaiting_voice, shout_request = nil, nil
        elseif voice_confirmation_available and item.attempts == 1 and clock >= item.retry_at then
            item.attempts = 2
            if item.unit == unit then send_voice(unit) end
        end
        return
    end
    if pending_reply then
        update_reply(unit)
        return
    end
    if pending_cheer then
        if pending_cheer.unit ~= unit then
            pending_cheer = nil
        elseif clock >= pending_cheer.check_at then
            local dialogue = ScriptUnit.has_extension(unit, "dialogue_system")
            local speaking = dialogue and dialogue:is_currently_playing_dialogue()
            if not speaking then
                pending_cheer = nil
                awaiting_voice = { unit = unit, retry_at = clock + 1, expires_at = clock + 2, attempts = 1 }
                send_voice(unit)
                return
            else
                pending_cheer.attempts = pending_cheer.attempts + 1
                if pending_cheer.attempts >= 3 then
                    pending_cheer = nil
                else
                    pending_cheer.check_at = clock + 1
                end
            end
        end
    end
    if not kind or clock < next_voice_at then return end
    local chance = settings[kind]
    local roll = chance > 0 and chance < 100 and math.random(1, 100) or nil
    if chance <= 0 or (roll and roll > chance) then
        return
    end
    if reply then
        pending_reply = reply
        update_reply(unit)
        return
    end
    begin_cheer(unit)
end

function mod.keybind_emperor()
    local input = Managers.input
    local ui = Managers.ui
    if input and input.cursor_active and input:cursor_active() then return end
    if ui and ui.using_input and ui:using_input(true) then return end
    local player = Managers.player and Managers.player:local_player_safe(1)
    local unit = player and player.player_unit
    if not unit or not ALIVE[unit] then return end
    manual_confirmation_until = clock + 2
    if awaiting_voice then awaiting_voice.manual_overlap = true end
    voice_request_serial = voice_request_serial + 1
    manual_request = { unit = unit, expires_at = clock + 1, serial = voice_request_serial }
    local ok = pcall(Vo.on_demand_vo_event, unit, VoQueryConstants.concepts.on_demand_com_wheel,
        VoQueryConstants.trigger_ids.com_wheel_vo_for_the_emperor)
    if not ok then
        manual_request = nil
    end
end

local function confirm_voice(extension, event, event_id)
    local manual = manual_request
    if manual and manual.sound and clock <= manual.expires_at and extension:get_unit() == manual.unit and
        manual.sound == event.sound_event then
        return
    end
    local item = awaiting_voice
    if not item or clock >= item.expires_at or extension:get_unit() ~= item.unit then return end
    if item.manual_overlap then return end
    if type(event_id) ~= "number" or event_id <= 0 or event.type ~= "vorbis_external" then return end
    local choice = extension._vo_choice and extension._vo_choice.com_wheel_vo_for_the_emperor
    local sounds = choice and choice.sound_events
    if not sounds then return end
    for i = 1, #sounds do
        if sounds[i] == event.sound_event then
            awaiting_voice = nil
            shout_request = nil
            local cooldown = settings.cooldown
            local duration = cooldown > 0 and cooldown * (0.75 + math.random() * 0.5) or 0
            next_voice_at = clock + duration
            if cooldown > 0 then clear_streak() end
            return
        end
    end
end

local function select_shout(sound_event, choice)
    local chance = settings.emperor_preference_chance
    if chance <= 0 or (chance < 100 and math.random() >= chance / 100) then return end
    local personality = sound_event and sound_event:match("^loc_([%w_]+)__")
    local sounds = choice and choice.sound_events
    if not personality or not sounds then return end
    local prefix = "loc_" .. personality .. "__com_wheel_vo_for_the_emperor_"
    local allow_second = PAIRED_SHOUTS[personality:match("^([^_]+)")]
    local first, second
    for i = 1, #sounds do
        if sounds[i] == prefix .. "01" then
            first = i
        elseif allow_second and sounds[i] == prefix .. "02" then
            second = i
        end
    end
    local index = first
    if second and (not first or math.random(2) == 2) then index = second end
    if index then
        return sounds[index], choice.sound_events_duration and choice.sound_events_duration[index]
    end
end

local function scoped_shout(extension, sound_event)
    local request = shout_request
    local manual = manual_request
    if manual and clock > manual.expires_at then manual_request = nil; manual = nil end
    if request and clock > request.expires_at then shout_request = nil; request = nil end
    local is_manual = manual and not manual.selected and (not request or manual.serial > request.serial)
    if is_manual then request = manual end
    if not request then return end
    if clock > request.expires_at or extension:get_unit() ~= request.unit then
        if clock > request.expires_at then shout_request = nil end
        return
    end
    if is_manual then manual.selected = true else shout_request = nil end
    local choice = extension._vo_choice and extension._vo_choice.com_wheel_vo_for_the_emperor
    local shout, duration = select_shout(sound_event, choice)
    if is_manual then
        manual.sound = sound_event
        manual.expires_at = clock + 1
    elseif manual and manual.sound == sound_event then
        manual_request = nil
    end
    if not shout then return end
    if is_manual then
        manual.sound = shout
        manual.expires_at = clock + 1
    elseif manual and manual.sound == shout then
        manual_request = nil
    end
    return shout, duration
end

local function select_dialogue_shout(extension, dialogue_name, sound_event)
    if type(sound_event) == "string" and (dialogue_name == "com_wheel_vo_for_the_emperor" or sound_event:find("__com_wheel_vo_for_the_emperor_", 1, true)) then
        return scoped_shout(extension, sound_event)
    end
end

local function observe_voice_playback(extension, event, event_id)
    local reply = pending_reply or candidate_reply
    if reply and reply.extension == extension and
        event.type == "vorbis_external" and event_id ~= reply.event_id and
        type(event_id) == "number" and event_id > 0 then
        cancel_reply(extension)
    end
    if awaiting_voice then
        pcall(confirm_voice, extension, event, event_id)
    end
    observe_reply(extension, event, event_id)
end

hook_require("scripts/extension_systems/dialogue/dialogue_extension", function(class)
    if type(class.play_event) ~= "function" or type(class.get_unit) ~= "function" then
        return
    end
    if type(class.get_dialogue_event) == "function" then
        mod:hook(class, "get_dialogue_event", function(func, self, dialogue_name, dialogue_index)
            local sound_event, subtitles_event, duration = func(self, dialogue_name, dialogue_index)
            if not shout_request and not manual_request then
                return sound_event, subtitles_event, duration
            end
            local ok, shout, shout_duration = pcall(select_dialogue_shout, self, dialogue_name, sound_event)
            if ok and shout then
                return shout, shout, shout_duration or duration
            end
            return sound_event, subtitles_event, duration
        end)
    end
    mod:hook(class, "play_event", function(func, extension, event)
        local event_id = func(extension, event)
        pcall(observe_voice_playback, extension, event, event_id)
        return event_id
    end)
    if type(class.stop_currently_playing_vo) == "function" then
        mod:hook(class, "stop_currently_playing_vo", function(func, extension, ...)
            pcall(cancel_reply, extension)
            return func(extension, ...)
        end)
    end
    voice_confirmation_available = true
end)

function mod.on_game_state_changed(status, state_name)
    if state_name == "StateGameplay" then
        gameplay = status == "enter"
        mission_join_pending = nil
        reset()
        sync_event_listeners()
    end
end

function mod.on_unload()
    gameplay = false
    mission_join_pending = nil
    reset()
    unregister_event_listeners()
end

local function assist_completed(self, world, interactor, component, t, result)
    if settings.assist_chance <= 0 or result ~= InteractionSettings.results.success then
        return
    end
    local unit = local_unit()
    if not unit or interactor ~= unit then
        return
    end
    local target = component and component.target_unit
    local spawn = Managers.state.player_unit_spawn
    if not target or target == unit or not ALIVE[target] or not spawn or not spawn:owner(target) then
        return
    end
    local previous = recent_assists[target]
    if previous and clock - previous < 1 then
        return
    end
    recent_assists[target] = clock
    offer("assist_chance")
end

for _, name in ipairs({ "revive_interaction", "rescue_interaction", "remove_net_interaction", "pull_up_interaction" }) do
    hook_require("scripts/extension_systems/interaction/interactions/" .. name, function(class)
        mod:hook_safe(class, "stop", assist_completed)
    end)
end

function mod:on_left_safe_zone()
    if not gameplay or settings.elevator_chance <= 0 then return end
    local mode = Managers.state and Managers.state.game_mode
    if not mode or mode:game_mode_name() ~= "expedition" then return end
    local unit = local_unit()
    if not unit then return end
    offer("elevator_chance")
end

function mod:on_boss_encounter_start(unit)
    if not gameplay or settings.boss_encounter_chance <= 0 then return end
    if not unit or not ALIVE[unit] then return end
    local current_unit = local_unit()
    if not current_unit then return end
    offer("boss_encounter_chance")
end

function mod:on_combat_feed_kill(attacker, target)
    if not gameplay then return end
    if settings.boss_chance <= 0 and settings.killstreak_chance <= 0 then return end
    if not target or not ALIVE[target] or dead_targets[target] then
        return
    end
    local unit = local_unit()
    if not unit then return end
    local spawn = Managers.state and Managers.state.player_unit_spawn
    if not attacker or not spawn or not spawn:owner(attacker) then return end
    local data = ScriptUnit.has_extension(target, "unit_data_system")
    local breed = data and data:breed()
    if not Breed.is_minion(breed) then return end
    local tags = breed.tags or {}
    local boss = breed.is_boss or tags.monster
    dead_targets[target] = true
    if boss then
        offer("boss_chance")
        return
    end
    if attacker ~= unit then return end
    if not (tags.elite or tags.special) then return end
    if clock < next_voice_at or settings.killstreak_chance <= 0 then
        return
    end
    if not streak_start or clock - streak_start >= 10 then
        clear_streak()
        streak_start = clock
    end
    if streak_used then
        return
    end
    priority_kills = priority_kills + 1
    if priority_kills >= 3 then
        streak_used = true
        offer("killstreak_chance")
    end
end

sync_event_listeners()

hook_require("scripts/extension_systems/ability/player_unit_ability_extension", function(class)
    local function report_ability(self, kind, amount)
        if kind ~= "combat_ability" or not amount or amount <= 0 then return end
        local data = self._unit_data_extension
        if data and data.is_resimulating then return end
        local unit = local_unit()
        if unit and self._unit == unit and last_ability_at ~= clock then
            last_ability_at = clock
            offer("ability_chance")
        end
    end
    local function report_usage_cost(self, kind, ...)
        if gameplay and settings.ability_chance > 0 then
            pcall(report_ability, self, kind, ...)
        end
        return ...
    end
    mod:hook(class, "consume_ability_usage_cost", function(func, self, kind, ...)
        return report_usage_cost(self, kind, func(self, kind, ...))
    end)
end)

hook_require("scripts/extension_systems/weapon/actions/action_use_syringe", function(class)
    mod:hook_safe(class, "start", function(self)
        local data = self._unit_data_extension
        if not data or not data.is_resimulating then used_syringes[self] = nil end
    end)
    mod:hook_safe(class, "_report_use_to_stat_system", function(self, target)
        local data = self._unit_data_extension
        if data and data.is_resimulating then return end
        if settings.stimm_chance <= 0 then used_syringes[self] = true; return end
        local unit = local_unit()
        if not unit or self._player_unit ~= unit or used_syringes[self] then
            return
        end
        local spawn = Managers.state.player_unit_spawn
        if not target or not ALIVE[target] or not spawn or not spawn:owner(target) then
            return
        end
        used_syringes[self] = true
        offer("stimm_chance")
    end)
end)

local function deployable_placed(self, action_settings)
    local unit = local_unit()
    if not unit or self._player_unit ~= unit then
        return
    end
    local deployable = action_settings and action_settings.deployable_settings
    if deployable and deployable.name == "medical_crate" then
        offer("deployable_chance")
    end
end

local function pickup_placed(self, action_settings)
    local unit = local_unit()
    if not unit or self._player_unit ~= unit then
        return
    end
    local template = self._weapon_template
    local pickup_name = action_settings and action_settings.pickup_name or template and template.pickup_name
    if pickup_name == "ammo_cache_deployable" then
        offer("deployable_chance")
    end
end

hook_require("scripts/extension_systems/weapon/actions/action_place_base", function(class)
    local reported_placements = weak_keys()
    mod:hook_safe(class, "start", function(self)
        local data = self._unit_data_extension
        if not data or not data.is_resimulating then
            reported_placements[self] = nil
        end
    end)
    local function placement_trigger(self, dt, t, time_in_action)
        local data = self._unit_data_extension
        if data and data.is_resimulating then return false end
        local action_settings = self._action_settings
        local action_component = self._action_component
        local weapon_action_component = self._weapon_action_component
        local can_place = action_component and action_component.can_place
        local time_scale = weapon_action_component and weapon_action_component.time_scale
        local placed = false
        if can_place and action_settings and time_scale and time_scale > 0 then
            local place_time = action_settings.place_time or action_settings.total_time
            local can_place_time = action_component.can_place_time
            local available_time = can_place_time and t - can_place_time or time_in_action
            placed = place_time and ActionUtility.is_within_trigger_time(available_time, dt, place_time / time_scale)
        end
        return placed, action_settings
    end
    local function report_placement(self, action_settings)
        reported_placements[self] = true
        if action_settings.deployable_settings then deployable_placed(self, action_settings)
        else pickup_placed(self, action_settings) end
    end
    mod:hook(class, "fixed_update", function(func, self, dt, t, time_in_action)
        if not gameplay or settings.deployable_chance <= 0 or reported_placements[self] then
            return func(self, dt, t, time_in_action)
        end
        local ok, placed, action_settings = pcall(placement_trigger, self, dt, t, time_in_action)
        local result = func(self, dt, t, time_in_action)
        if ok and placed then pcall(report_placement, self, action_settings) end
        return result
    end)
end)

hook_require("scripts/extension_systems/weapon/actions/action_throw_grenade", function(class)
    local function pending_grenade(self)
        local data = self._unit_data_extension
        return not (data and data.is_resimulating) and self._spawn_at_time ~= nil
    end
    local function report_grenade(self)
        if self._spawn_at_time ~= nil then return end
        local unit = local_unit()
        if unit and self._player_unit == unit then offer("grenade_chance") end
    end
    mod:hook(class, "fixed_update", function(func, self, dt, t, time_in_action)
        if not gameplay or settings.grenade_chance <= 0 or self._spawn_at_time == nil then
            return func(self, dt, t, time_in_action)
        end
        local ok, pending_throw = pcall(pending_grenade, self)
        local result = func(self, dt, t, time_in_action)
        if ok and pending_throw then pcall(report_grenade, self) end
        return result
    end)
end)
