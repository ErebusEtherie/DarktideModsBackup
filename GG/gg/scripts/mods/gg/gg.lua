local mod = get_mod("gg")

local function valid_message_pool(pool)
    if type(pool) ~= "table" then
        return false
    end
    local count, maximum = 0, 0
    for index, text in pairs(pool) do
        if type(index) ~= "number" or index < 1 or index % 1 ~= 0
            or type(text) ~= "string" or not text:find("%S") then
            return false
        end
        count = count + 1
        maximum = math.max(maximum, index)
    end
    return count == maximum
end

local function load_custom_messages(messages)
    local file, err, code = Mods.lua.io.open("./../mods/gg/scripts/mods/gg/gg_messages.lua", "r")
    if not file then
        if code ~= 2 then
            mod:error("Cannot read mods/gg/scripts/mods/gg/gg_messages.lua: %s", tostring(err))
        end
        return
    end
    local source
    source, err = file:read("*all")
    file:close()
    local chunk
    if source then
        chunk, err = Mods.lua.loadstring(source, "@mods/gg/scripts/mods/gg/gg_messages.lua")
    end
    if not chunk then
        mod:error("Cannot load mods/gg/scripts/mods/gg/gg_messages.lua: %s", tostring(err))
        return
    end
    local ok, custom = pcall(chunk)
    if not ok then
        mod:error("Cannot load mods/gg/scripts/mods/gg/gg_messages.lua: %s", tostring(custom))
        return
    end
    if type(custom) ~= "table" then
        mod:error("mods/gg/scripts/mods/gg/gg_messages.lua must return a table. Using default messages.")
        return
    end
    for event, pool in pairs(custom) do
        if messages[event] == nil then
            mod:warning("Unknown event '%s' in mods/gg/scripts/mods/gg/gg_messages.lua. Ignoring it.", tostring(event))
        elseif valid_message_pool(pool) then
            messages[event] = pool
        else
            mod:warning("Invalid pool '%s' in mods/gg/scripts/mods/gg/gg_messages.lua. Using its default messages.", tostring(event))
        end
    end
end

local messages = mod:io_dofile("gg/scripts/mods/gg/gg_messages_default")
if type(messages) ~= "table" or next(messages) == nil then
    mod:error("Invalid gg_messages_default.lua. Reinstall GG; messages are disabled.")
    return
end
for event, pool in pairs(messages) do
    if type(event) ~= "string" or not valid_message_pool(pool) then
        mod:error("Invalid pool '%s' in gg_messages_default.lua. Reinstall GG; messages are disabled.", tostring(event))
        return
    end
end
load_custom_messages(messages)

local ActionUtility = require("scripts/extension_systems/weapon/actions/utilities/action_utility")
local ChaosDaemonhostSettings = require("scripts/settings/monster/chaos_daemonhost_settings")
local ChatManagerConstants = require("scripts/foundation/managers/chat/chat_manager_constants")
local PlayerUnitStatus = require("scripts/utilities/attack/player_unit_status")
local Vo = require("scripts/utilities/vo")
local VoQueryConstants = require("scripts/settings/dialogue/vo_query_constants")
local JOIN_DELAY = 2
local HELP_DELAY = 8
local SORRY_COOLDOWN = 5
local GREETING_CHECK_INTERVAL = 0.25
local help_states = {
    pounced = true,
    netted = true,
    ledge_hanging = true,
    knocked_down = true,
    consumed = true,
    grabbed = true,
}
local sorry_events = {
    barrel_explosion = "sorry_for_barrel",
    barrel_explosion_close = "sorry_for_barrel",
    fire_barrel_explosion = "sorry_for_barrel",
    fire_barrel_explosion_close = "sorry_for_barrel",
    poxwalker_explosion = "sorry_for_poxburster",
    poxwalker_explosion_close = "sorry_for_poxburster",
    poxwalker_explosion_mild = "sorry_for_poxburster",
    poxwalker_explosion_close_mild = "sorry_for_poxburster",
}
local mission_modes = {
    coop_complete_objective = true,
    survival = true,
    expedition = true,
}
local thanks_types = {
    saved = true,
    rescued = true,
    stimmed = true,
    cleansed = true,
    gifted = true,
}
local daemonhost_stages = {
    [ChaosDaemonhostSettings.stages.passive] = true,
    [ChaosDaemonhostSettings.stages.agitated] = true,
    [ChaosDaemonhostSettings.stages.disturbed] = true,
    [ChaosDaemonhostSettings.stages.about_to_wake_up] = true,
}
local boss_breeds = {
    chaos_beast_of_nurgle = true,
    chaos_spawn = true,
    chaos_plague_ogryn = true,
    chaos_ogryn_houndmaster = true,
}
local pickup_tags = {
    pocketable_ammo_cache_over_here = {
        event = "ammo_crate_tagged",
        pickup = "ammo_cache_pocketable",
    },
    pocketable_medical_crate_over_here = {
        event = "medical_crate_tagged",
        pickup = "medical_crate_pocketable",
    },
    syringe_corruption_over_here = {
        event = "med_stimm_tagged",
        pickup = "syringe_corruption_pocketable",
    },
    small_grenade_over_here = {
        event = "grenade_tagged",
        pickup = "small_grenade",
    },
}
local active = false
local ended = false
local joined_in_progress = false
local seen_players = {}
local greetings = {}
local next_join_check = 0
local party_id
local party_members = {}
local party_greetings = {}
local party_self_greeted = false
local party_listener = {}
local party_events
local next_party_send
local placements = setmetatable({}, { __mode = "k" })
local announced_pickups = setmetatable({}, { __mode = "k" })
local announced_health_stations = setmetatable({}, { __mode = "k" })
local announced_daemonhosts = setmetatable({}, { __mode = "k" })
local announced_bosses = setmetatable({}, { __mode = "k" })
local tag_listener = false
local boss_listener = false
local pending
local help_unit
local help_at
local awaiting_voice
local voice_confirmation_available = false
local update_pending
local update_greetings
local sync_update
local send_notification
local event_manager
local next_thanks_at = 0
local next_sorry_at = {}
local hooked_targets = {}

local function hook_require(path, callback)
    mod:hook_require(path, function(class)
        local key = class or path
        if hooked_targets[key] then
            return
        end
        hooked_targets[key] = true
        callback(class)
    end)
end

local function reset_mission()
    if event_manager then
        event_manager:unregister(mod, "chat_manager_updated_channel_state")
        event_manager:unregister(mod, "unit_registered")
        if tag_listener then
            event_manager:unregister(mod, "event_smart_tag_created")
        end
        event_manager = nil
    end
    tag_listener = false
    boss_listener = false
    active = false
    ended = false
    joined_in_progress = false
    seen_players = {}
    greetings = {}
    next_join_check = 0
    placements = setmetatable({}, { __mode = "k" })
    announced_pickups = setmetatable({}, { __mode = "k" })
    announced_health_stations = setmetatable({}, { __mode = "k" })
    announced_daemonhosts = setmetatable({}, { __mode = "k" })
    announced_bosses = setmetatable({}, { __mode = "k" })
    pending = nil
    help_unit, help_at = nil, nil
    awaiting_voice = nil
    sync_update()
    next_thanks_at = 0
    next_sorry_at = {}
end

local function can_send_in_mission()
    if not active or ended then
        return false
    end
    local game_mode = Managers.state.game_mode
    local state = game_mode and game_mode:game_mode_state()
    return state and state ~= "outro_cinematic" and state ~= "done"
end

local function sync_tag_listener()
    if not event_manager then
        return
    end
    local enabled = active and not ended and (mod:get("ammo_crate_tagged")
        or mod:get("medical_crate_tagged") or mod:get("health_station_tagged")
        or mod:get("med_stimm_tagged") or mod:get("grenade_tagged"))
    if enabled and not tag_listener then
        event_manager:register(mod, "event_smart_tag_created", "smart_tag_created")
        tag_listener = true
    elseif not enabled and tag_listener then
        event_manager:unregister(mod, "event_smart_tag_created")
        tag_listener = false
    end
end

local function sync_boss_listener()
    if not event_manager then
        return
    end
    local enabled = active and not ended and mod:get("boss_spawned")
    if enabled and not boss_listener then
        event_manager:register(mod, "unit_registered", "unit_registered")
        boss_listener = true
    elseif not enabled and boss_listener then
        event_manager:unregister(mod, "unit_registered")
        boss_listener = false
    end
end

sync_update = function()
    local callback = (help_at or next_party_send or next(greetings) or awaiting_voice or (pending and (pending.opening or pending.check_at))) and update_pending or nil
    if mod.update ~= callback then
        mod.update = callback
    end
end

local function valid_unit(unit)
    local player = Managers.player:local_player_safe(1)
    return player and player.player_unit == unit and ALIVE[unit]
end

local function sync_help(unit)
    if not unit or not mod:get("help") or not can_send_in_mission() or not valid_unit(unit) then
        return
    end
    local data = ScriptUnit.has_extension(unit, "unit_data_system")
    local state = data and data:read_component("character_state")
    if state and help_states[state.state_name] then
        if help_unit ~= unit then
            help_unit = unit
            help_at = Managers.time:time("main") + HELP_DELAY
            sync_update()
        end
    elseif help_unit then
        help_unit, help_at = nil, nil
        sync_update()
    end
end

local function player_key(player)
    return player:account_id() or player:unique_id()
end

local function find_mission_channel_handle(chat)
    for handle, channel in pairs(chat:connected_chat_channels()) do
        if channel.tag == ChatManagerConstants.ChannelTag.MISSION then
            return handle
        end
    end
end

local function format_message(event, text)
    local color = mod:get(event .. "_color")
    local r, g, b = color[2], color[3], color[4]
    return string.format("{#color(%d,%d,%d)}%s{#reset()}", r, g, b, text)
end

local function voice_enabled()
    return mod:get("thank_you") and mod:get("thank_you_use_system_text")
        and mod:get("thank_you_use_system_voice")
end

local function send_voice(unit)
    local ok = pcall(Vo.on_demand_vo_event, unit, VoQueryConstants.concepts.on_demand_com_wheel,
        VoQueryConstants.trigger_ids.com_wheel_vo_thank_you)
    if not ok then
        awaiting_voice = nil
    end
    sync_update()
end

local function flush_pending()
    if not active or not pending then
        return
    end
    local t = Managers.time:time("main")
    if pending.opening then
        if pending.next_check_at and t < pending.next_check_at then
            return
        end
        pending.next_check_at = t + GREETING_CHECK_INTERVAL
    end
    if not mod:get(pending.event) or (not ended and not can_send_in_mission()) then
        pending = nil
        sync_update()
        return
    end
    if pending.event == "thank_you" then
        if not valid_unit(pending.unit)
            or (not pending.check_at and t > pending.expires_at) then
            pending = nil
            sync_update()
            return
        end
    end
    if pending.opening then
        local player = Managers.player:local_player_safe(1)
        local unit = player and player.player_unit
        local camera = Managers.state.camera
        local cinematic = Managers.state.cinematic
        if not unit or not ALIVE[unit] or not camera or not camera:has_proper_3d_camera()
            or not cinematic or not cinematic:mission_intro_played()
            or cinematic:is_playing() or cinematic:has_queued_stories() then
            pending.unit, pending.ready_at = nil, nil
            return
        end
        if pending.unit ~= unit then
            pending.unit = unit
            pending.ready_at = t + 2
        end
        if t < pending.ready_at then
            return
        end
        pending.opening = nil
        sync_update()
    end
    if pending.check_at and t < pending.check_at then
        return
    end
    local chat = Managers.chat
    if not chat then
        if pending.check_at then
            pending = nil
            sync_update()
        end
        return
    end
    local handle = find_mission_channel_handle(chat)
    if handle then
        local message = pending
        local with_voice = message.voice and voice_enabled()
        if with_voice then
            local dialogue = ScriptUnit.has_extension(message.unit, "dialogue_system")
            local speaking = dialogue and dialogue.is_currently_playing_dialogue
                and dialogue:is_currently_playing_dialogue()
            message.attempts = (message.attempts or 0) + 1
            if speaking and message.attempts < 3 then
                message.check_at = t + 1
                sync_update()
                return
            end
        end
        pending = nil
        if message.key then
            chat:send_loc_channel_message(handle, message.key, nil)
            if with_voice then
                if voice_confirmation_available then
                    local requested_at = Managers.time:time("main")
                    awaiting_voice = {
                        unit = message.unit,
                        retry_at = requested_at + 1,
                        expires_at = requested_at + 2,
                    }
                end
                send_voice(message.unit)
            end
        else
            chat:send_channel_message(handle, format_message(message.event, message.text))
        end
        sync_update()
        return
    end
    if pending.check_at then
        pending = nil
        sync_update()
    end
end

update_pending = function()
    if help_at and Managers.time:time("main") >= help_at then
        local unit = help_unit
        sync_help(unit)
        help_at = nil
        if help_unit == unit then
            send_notification("help", unit)
        end
        sync_update()
    end
    if next_party_send and Managers.time:time("main") >= next_party_send then
        party_listener:updated()
    end
    if next(greetings) then
        update_greetings()
    end
    if pending and pending.opening then
        flush_pending()
    end
    local item = awaiting_voice or (pending and pending.event == "thank_you" and pending)
    if not item then
        return
    end
    if not can_send_in_mission() or not valid_unit(item.unit) then
        awaiting_voice = nil
        if pending and pending.event == "thank_you" then
            pending = nil
        end
        sync_update()
    elseif awaiting_voice then
        local t = Managers.time:time("main")
        if not voice_enabled() or t >= item.expires_at then
            awaiting_voice = nil
            sync_update()
        elseif item.retry_at and t >= item.retry_at then
            item.retry_at = nil
            send_voice(item.unit)
        end
    elseif item.check_at and Managers.time:time("main") >= item.check_at then
        flush_pending()
    end
end

local function random_text(event)
    local pool = messages[event]
    if type(pool) ~= "table" or #pool == 0 then
        return
    end
    local text = pool[math.random(#pool)]
    if type(text) ~= "string" or not text:find("%S") then
        return
    end
    return text
end

local function sync_party_wait()
    local waiting = next(party_greetings)
    if waiting and not party_events then
        party_events = Managers.event
        party_events:register(party_listener, "chat_manager_updated_channel_state", "updated")
        party_events:register(party_listener, "chat_manager_participant_added", "updated")
        party_events:register(party_listener, "chat_manager_participant_removed", "updated")
    elseif not waiting and party_events then
        party_events:unregister(party_listener, "chat_manager_updated_channel_state")
        party_events:unregister(party_listener, "chat_manager_participant_added")
        party_events:unregister(party_listener, "chat_manager_participant_removed")
        party_events = nil
    end
    next_party_send = nil
    for _, item in pairs(party_greetings) do
        if item.send_at and (not next_party_send or item.send_at < next_party_send) then
            next_party_send = item.send_at
        end
    end
    sync_update()
end

local function reset_party(id)
    party_id = id
    party_members = {}
    party_greetings = {}
    party_self_greeted = false
    sync_party_wait()
end

local function party_covers_player(player)
    local id = player_key(player)
    return party_members[id] and (party_members[id] == "greeted" or party_greetings[id] or party_greetings[true])
end

party_listener.updated = function()
    if not next(party_greetings) then
        sync_party_wait()
        return
    end
    local party = Managers.party_immaterium
    if not party or party:party_id() ~= party_id then
        party_greetings = {}
        sync_party_wait()
        return
    end
    local chat = Managers.chat
    local handle = chat and chat._party_id_session_handles[party_id]
    local channel = handle and chat:sessions()[handle]
    local ready = {}
    if channel and channel.tag == ChatManagerConstants.ChannelTag.PARTY
        and channel.session_text_state == ChatManagerConstants.ChannelConnectionState.CONNECTED then
        for _, participant in pairs(channel.participants) do
            if participant.is_validated and not participant.is_current_user and party_members[participant.account_id] then
                ready[participant.account_id] = true
            end
        end
    end
    local t = Managers.time:time("main")
    for account_id, item in pairs(party_greetings) do
        if not mod:get(item.event) or (account_id == true and not next(party_members))
            or (account_id ~= true and not party_members[account_id]) then
            party_greetings[account_id] = nil
        elseif not (ready[account_id] or (account_id == true and next(ready))) then
            item.send_at, item.handle = nil, nil
        elseif not item.send_at or item.handle ~= handle then
            item.send_at, item.handle = t + JOIN_DELAY, handle
        elseif t >= item.send_at then
            party_greetings[account_id] = nil
            if account_id == true then
                party_self_greeted = true
                for id in pairs(party_members) do
                    party_members[id] = "greeted"
                end
            else
                party_members[account_id] = "greeted"
            end
            chat:send_channel_message(handle, format_message(item.event, item.text))
        end
    end
    sync_party_wait()
end

local function offer_party(event, account_id)
    if not mod:get(event) then
        return
    end
    if account_id ~= true and seen_players[account_id] == "greeted" then
        party_members[account_id] = "greeted"
        return
    end
    local text = random_text(event)
    if not text then
        return
    end
    party_greetings[account_id] = {event = event, text = text}
    if account_id == true and pending and pending.event == "self_joined" then
        pending = nil
    end
    for player in pairs(greetings) do
        if party_covers_player(player) then
            greetings[player] = nil
        end
    end
end

local function update_party(id, members)
    if not mod:get("party_self_joined") and not mod:get("party_player_joined") then
        return
    end
    local previous_id = party_id
    local previous_members = party_members
    if id ~= previous_id then
        party_greetings = {}
        party_self_greeted = false
        previous_members = {}
    end
    party_id = id
    party_members = {}
    for _, member in ipairs(members) do
        local account_id = member:account_id()
        party_members[account_id] = previous_members[account_id] or true
    end
    if previous_id and id ~= "" then
        if id ~= previous_id then
            if next(party_members) then
                offer_party("party_self_joined", true)
            end
        elseif not party_greetings[true] then
            for account_id in pairs(party_members) do
                if not previous_members[account_id] then
                    offer_party("party_player_joined", account_id)
                end
            end
        end
    end
    party_listener:updated()
end

local function seed_party()
    local party = Managers.party_immaterium
    if party and party:party_id() ~= "" then
        update_party(party:party_id(), party:other_members())
    end
end

update_greetings = function()
    local t = Managers.time:time("main")
    if t < next_join_check then
        return
    end
    next_join_check = t + GREETING_CHECK_INTERVAL
    if not can_send_in_mission() or not mod:get("player_joined") then
        greetings = {}
        sync_update()
        return
    end
    for player, item in pairs(greetings) do
        if Managers.player:player(player:peer_id(), player:local_player_id()) ~= player
            or not player:is_human_controlled() or party_covers_player(player) then
            greetings[player] = nil
        else
            local unit = player.player_unit
            local data = unit and ALIVE[unit] and ScriptUnit.has_extension(unit, "unit_data_system")
            local state = data and data:read_component("character_state")
            if not state or not state.state_name or state.state_name == "" or PlayerUnitStatus.is_disabled(state) then
                item.unit, item.send_at = nil, nil
            elseif item.unit ~= unit then
                item.unit, item.send_at = unit, t + JOIN_DELAY
            elseif t >= item.send_at then
                greetings[player] = nil
                local chat = Managers.chat
                local text = random_text("player_joined")
                if chat and text then
                    local handle = find_mission_channel_handle(chat)
                    if handle then
                        chat:send_channel_message(handle, format_message("player_joined", text))
                        seen_players[player_key(player)] = "greeted"
                    end
                end
            end
        end
    end
    sync_update()
end

local function offer(event)
    if not mod:get(event) or (event == "self_joined" and (party_self_greeted or party_greetings[true])) then
        return
    end
    local text = random_text(event)
    if not text then
        return
    end
    pending = {
        event = event,
        text = text,
        opening = event == "mission_started" or event == "self_joined",
    }
    sync_update()
    flush_pending()
end

send_notification = function(event, unit)
    if not mod:get(event) or not can_send_in_mission() or not valid_unit(unit) then
        return
    end
    local chat = Managers.chat
    if not chat then
        return
    end
    local handle = find_mission_channel_handle(chat)
    if handle then
        local text = random_text(event)
        if text then
            chat:send_channel_message(handle, format_message(event, text))
            return true
        end
    end
end

local function enter_mission()
    local game_mode = Managers.state.game_mode
    if active or not game_mode or not mission_modes[game_mode:game_mode_name()] then
        return
    end
    active = true
    for _, player in pairs(Managers.player:human_players()) do
        seen_players[player_key(player)] = true
    end
    event_manager = Managers.event
    event_manager:register(mod, "chat_manager_updated_channel_state", "chat_channel_updated")
    sync_boss_listener()
    sync_tag_listener()
    local player = Managers.player:local_player_safe(1)
    sync_help(player and player.player_unit)
    if can_send_in_mission() then
        offer(joined_in_progress and "self_joined" or "mission_started")
    end
end

mod.chat_channel_updated = function()
    flush_pending()
end

mod.unit_registered = function(self, unit)
    if not mod:get("boss_spawned") or not unit or not ALIVE[unit] or not HEALTH_ALIVE[unit]
        or announced_bosses[unit] or not can_send_in_mission() then
        return
    end
    local data = ScriptUnit.has_extension(unit, "unit_data_system")
    local breed = data and data:breed()
    if not breed or not boss_breeds[breed.name] then
        return
    end
    local player = Managers.player:local_player_safe(1)
    if player and send_notification("boss_spawned", player.player_unit) then
        announced_bosses[unit] = true
    end
end

mod.smart_tag_created = function(self, tag, is_hotjoin_synced)
    if is_hotjoin_synced then
        return
    end
    local template = tag:template()
    if template and template.name == "health_station_over_here" then
        if not mod:get("health_station_tagged") or not can_send_in_mission() then
            return
        end
        local unit = tag:tagger_unit()
        local target = tag:target_unit()
        if not valid_unit(unit) or not target or not ALIVE[target] or announced_health_stations[target] then
            return
        end
        local station = ScriptUnit.has_extension(target, "health_station_system")
        if station and station:battery_in_slot() and station:charge_amount() > 0
            and send_notification("health_station_tagged", unit) then
            announced_health_stations[target] = true
        end
        return
    end
    local pickup = template and pickup_tags[template.name]
    if not pickup or not mod:get(pickup.event) or not can_send_in_mission() then
        return
    end
    local unit = tag:tagger_unit()
    if not valid_unit(unit) then
        return
    end
    local target = tag:target_unit()
    if not target or not ALIVE[target] or announced_pickups[target]
        or Unit.get_data(target, "pickup_type") ~= pickup.pickup then
        return
    end
    if send_notification(pickup.event, unit) then
        announced_pickups[target] = true
    end
end

mod.on_game_state_changed = function(status, state_name)
    if state_name == "StateGameplay" then
        reset_mission()
    end
end

mod.on_unload = function()
    reset_party()
    reset_mission()
end

mod.on_setting_changed = function(setting_id)
    if setting_id == "help" then
        if not mod:get("help") then
            help_unit, help_at = nil, nil
        end
        local player = Managers.player:local_player_safe(1)
        sync_help(player and player.player_unit)
        sync_update()
        return
    end
    if setting_id == "party_self_joined" or setting_id == "party_player_joined" then
        if not mod:get("party_self_joined") and not mod:get("party_player_joined") then
            reset_party()
        elseif not party_id then
            seed_party()
        else
            party_listener:updated()
        end
        return
    end
    if setting_id == "player_joined" then
        if not mod:get(setting_id) then
            greetings = {}
            sync_update()
        end
        return
    end
    if setting_id == "mission_started" or setting_id == "self_joined" then
        if pending and pending.event == setting_id and not mod:get(setting_id) then
            pending = nil
            sync_update()
        end
        return
    end
    if setting_id == "ammo_crate_deployed" or setting_id == "medical_crate_deployed" then
        if not mod:get(setting_id) then
            for action, event in pairs(placements) do
                if event == setting_id then
                    placements[action] = nil
                end
            end
        end
        return
    end
    if setting_id == "ammo_crate_tagged" or setting_id == "medical_crate_tagged"
        or setting_id == "health_station_tagged" or setting_id == "med_stimm_tagged"
        or setting_id == "grenade_tagged" then
        sync_tag_listener()
        return
    end
    if setting_id == "boss_spawned" then
        sync_boss_listener()
        return
    end
    if setting_id ~= "thank_you" and setting_id ~= "thank_you_use_system_text"
        and setting_id ~= "thank_you_use_system_voice" then
        return
    end
    awaiting_voice = nil
    if pending and pending.event == "thank_you" then
        if setting_id == "thank_you_use_system_voice" then
            pending.voice = nil
            pending.check_at = nil
            pending.attempts = nil
            flush_pending()
        else
            pending = nil
        end
    end
    sync_update()
end

mod.on_settings_reset = function()
    reset_party()
    seed_party()
    sync_tag_listener()
    sync_boss_listener()
    local player = Managers.player:local_player_safe(1)
    sync_help(player and player.player_unit)
    greetings = {}
    awaiting_voice = nil
    if pending and (pending.event == "thank_you" or pending.event == "mission_started" or pending.event == "self_joined") then
        pending = nil
    end
    sync_update()
end

hook_require("scripts/extension_systems/smart_tag/smart_tag_system", function(class)
    mod:hook_safe(class, "_create_tag_locally", function(self, tag_id, template_name, unit, target, target_location, replies, is_hotjoin_synced)
        if is_hotjoin_synced or not mod:get("daemonhost_tagged") or not can_send_in_mission()
            or not valid_unit(unit) or not target or not ALIVE[target] or not HEALTH_ALIVE[target]
            or announced_daemonhosts[target] then
            return
        end
        local tag = self:tag_by_id(tag_id)
        local breed = tag and tag:breed()
        if not breed or breed.name ~= "chaos_daemonhost" then
            return
        end
        local game_session = Managers.state.game_session
        local session = game_session and game_session:game_session()
        local spawner = Managers.state.unit_spawner
        local object_id = spawner and spawner:game_object_id(target)
        if not session or not object_id then
            return
        end
        local stage = GameSession.game_object_field(session, object_id, "stage")
        if daemonhost_stages[stage] and send_notification("daemonhost_tagged", unit) then
            announced_daemonhosts[target] = true
        end
    end)
end)

hook_require("scripts/managers/attack_report/attack_report_manager", function(class)
    mod:hook_safe(class, "_process_attack_result", function(self, report)
        local profile = report.damage_profile
        local event = profile and sorry_events[profile.name]
        if not event or not mod:get(event)
            or not can_send_in_mission() then
            return
        end
        local t = Managers.time:time("main")
        if t < (next_sorry_at[event] or 0) then
            return
        end
        local unit = report.attacking_unit
        local target = report.attacked_unit
        if not unit or not target or target == unit or not valid_unit(unit) then
            return
        end
        local player = Managers.state.player_unit_spawn:owner(target)
        if player and player:is_human_controlled() and send_notification(event, unit) then
            next_sorry_at[event] = t + SORRY_COOLDOWN
        end
    end)
end)

hook_require("scripts/extension_systems/character_state_machine/character_state_machine", function(class)
    mod:hook_safe(class, "_change_state", function(self, unit)
        if not self._unit_data_extension.is_resimulating then
            sync_help(unit)
        end
    end)
end)

hook_require("scripts/foundation/managers/extension/extension_manager", function(class)
    mod:hook_safe(class, "fixed_update_resimulate_unit", function(self, unit)
        sync_help(unit)
    end)
end)

hook_require("scripts/managers/party_immaterium/party_immaterium_manager", function(class)
    mod:hook_safe(class, "_handle_party_update_event", function(self, event)
        update_party(event.party_id, self:other_members())
    end)
    mod:hook_safe(class, "leave_party", function()
        reset_party("")
    end)
    mod:hook_safe(class, "reset", function()
        reset_party()
    end)
    mod:hook_safe(class, "destroy", function()
        reset_party()
    end)
end)

seed_party()

hook_require("scripts/extension_systems/weapon/actions/action_place_base", function(class)
    mod:hook_safe(class, "start", function(self)
        local data = self._unit_data_extension
        if data and data.is_resimulating then
            return
        end
        placements[self] = nil
        local action = self._action_settings
        local event
        if action.kind == "place_pickup" then
            local pickup = action.pickup_name or self._weapon_template.pickup_name
            if pickup == "ammo_cache_deployable" then
                event = "ammo_crate_deployed"
            end
        elseif action.kind == "place_deployable" then
            local deployable = action.deployable_settings
            if deployable and deployable.name == "medical_crate" then
                event = "medical_crate_deployed"
            end
        end
        if event and mod:get(event) and can_send_in_mission() and valid_unit(self._player_unit) then
            placements[self] = event
        end
    end)
    mod:hook(class, "fixed_update", function(func, self, dt, t, time_in_action)
        local event = placements[self]
        if not event then
            return func(self, dt, t, time_in_action)
        end
        local unit = self._player_unit
        local data = self._unit_data_extension
        local action = self._action_settings
        local component = self._action_component
        local scale = self._weapon_action_component.time_scale
        local elapsed = component.can_place_time and t - component.can_place_time or time_in_action
        local place_time = action.place_time or action.total_time
        if not (data and data.is_resimulating) and component.can_place and scale > 0
            and ActionUtility.is_within_trigger_time(elapsed, dt, place_time / scale)
            and (not action.ammunition_usage or action.ammunition_usage <= self:_current_ammo()) then
            placements[self] = nil
        else
            event = nil
        end
        local result = func(self, dt, t, time_in_action)
        if event then
            send_notification(event, unit)
        end
        return result
    end)
end)

hook_require("scripts/extension_systems/dialogue/dialogue_extension", function(class)
    if type(class.play_event) ~= "function" then
        return
    end
    voice_confirmation_available = true
    mod:hook(class, "play_event", function(func, self, event, ...)
        local event_id = func(self, event, ...)
        local item = awaiting_voice
        if item and Managers.time:time("main") < item.expires_at and self:get_unit() == item.unit
            and type(event_id) == "number" and event_id > 0 and event.type == "vorbis_external" then
            local choice = self._vo_choice and self._vo_choice.com_wheel_vo_thank_you
            local sounds = choice and choice.sound_events
            for i = 1, sounds and #sounds or 0 do
                if sounds[i] == event.sound_event then
                    awaiting_voice = nil
                    sync_update()
                    break
                end
            end
        end
        return event_id
    end)
end)

hook_require("scripts/extension_systems/cinematic_scene/cinematic_scene_system", function(class)
    mod:hook_safe(class, "rpc_cinematic_intro_played", function()
        joined_in_progress = true
    end)
end)

hook_require("scripts/game_states/game/gameplay_sub_states/gameplay_state_run", function(class)
    mod:hook_safe(class, "on_enter", function(self, parent, params)
        if params.shared_state and params.shared_state.is_server then
            enter_mission()
        end
    end)
    mod:hook_safe(class, "on_exit", reset_mission)
end)

hook_require("scripts/foundation/managers/unit_spawner/unit_spawner_manager", function(class)
    mod:hook_safe(class, "rpc_is_fully_hot_join_synced", enter_mission)
end)

hook_require("scripts/foundation/managers/player/player_manager", function(class)
    mod:hook_safe(class, "add_human_player", function(self, player_class, channel_id, peer_id, local_player_id)
        if not can_send_in_mission() then
            return
        end
        local player = self:player(peer_id, local_player_id)
        if not player or player == self:local_player_safe(1) or not player:is_human_controlled() then
            return
        end
        local key = player_key(player)
        if seen_players[key] then
            return
        end
        seen_players[key] = true
        if party_covers_player(player) then
            return
        end
        local pool = messages.player_joined
        if not mod:get("player_joined") or type(pool) ~= "table" or #pool == 0 then
            return
        end
        if pending and pending.event == "thank_you" and mod:get("thank_you") and valid_unit(pending.unit)
            and (pending.check_at or Managers.time:time("main") <= pending.expires_at) then
            return
        end
        greetings[player] = {}
        sync_update()
    end)
    mod:hook_safe(class, "_show_assist_notification", function(self, peer_id, assist_type)
        if not thanks_types[assist_type] or not mod:get("thank_you") or not can_send_in_mission() then
            return
        end
        local player = self:local_player_safe(1)
        local helper = self:player(peer_id, 1)
        local unit = player and player.player_unit
        if not unit or not ALIVE[unit] or not helper or helper == player
            or not helper:is_human_controlled() then
            return
        end
        local t = Managers.time:time("main")
        if pending and pending.event == "thank_you" and (pending.unit ~= unit
            or (not pending.check_at and t > pending.expires_at)) then
            pending = nil
        end
        if awaiting_voice and (awaiting_voice.unit ~= unit or t >= awaiting_voice.expires_at) then
            awaiting_voice = nil
        end
        sync_update()
        if t < next_thanks_at or awaiting_voice or (pending and pending.voice) then
            return
        end
        local key, text
        if mod:get("thank_you_use_system_text") then
            key = "loc_communication_wheel_thanks"
        else
            text = random_text("thank_you")
            if not text then
                return
            end
        end
        next_thanks_at = t + 2
        pending = {
            event = "thank_you",
            key = key,
            text = text,
            unit = unit,
            voice = key and mod:get("thank_you_use_system_voice"),
            expires_at = t + 10,
        }
        sync_update()
        flush_pending()
    end)
end)

hook_require("scripts/managers/game_mode/game_mode_manager", function(class)
    mod:hook_safe(class, "_set_end_conditions_met", function(self, outcome)
        if not active or ended or (outcome ~= "won" and outcome ~= "lost") then
            return
        end
        ended = true
        greetings = {}
        placements = setmetatable({}, { __mode = "k" })
        sync_tag_listener()
        sync_boss_listener()
        pending = nil
        help_unit, help_at = nil, nil
        awaiting_voice = nil
        sync_update()
        offer(outcome == "won" and "mission_completed" or "mission_failed")
    end)
end)
