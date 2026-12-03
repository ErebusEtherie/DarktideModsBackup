local mod = get_mod("ZipIt2"); if not mod then return end

local Breeds = require("scripts/settings/breed/breeds")
local DialogueBreedSettings = require("scripts/settings/dialogue/dialogue_breed_settings")
local type, pairs, table = type, pairs, table

local ENEMY_TAG_ALIASES = {
    cultist_holy_stubber_gunner = "cultist_gunner",
    chaos_mutant_charger = "cultist_mutant",
    monster = false,
    aggroed = false,
    seen_netgunner_flee = "renegade_netgunner",
}

local MUTANT_HARDCODED_SOUND_EVENTS = {
    "wwise/events/minions/play_enemy_mutant_charger_charge_growl",
    "wwise/events/minions/play_enemy_mutant_charger_smash_human",
    "wwise/events/minions/play_enemy_mutant_charger_smash_ogryn",
}

local function _breed_root_path(breed_name)
    return ("scripts/settings/breed/breeds/%s_breed"):format(breed_name)
end

local function _breed_nested_path(folder_name, breed_name)
    return ("scripts/settings/breed/breeds/%s/%s_breed"):format(folder_name, breed_name)
end

local function _resolve_breed_resource_path(breed_name)
    local root_path = _breed_root_path(breed_name)
    if mod.can_get(root_path) then
        return root_path
    end

    if mod.starts_with(breed_name, "chaos_") then
        local path = _breed_nested_path("chaos", breed_name)
        if mod.can_get(path) then return path end
    end

    if mod.starts_with(breed_name, "cultist_") then
        local path = _breed_nested_path("cultist", breed_name)
        if mod.can_get(path) then return path end
    end

    if mod.starts_with(breed_name, "renegade_") then
        local path = _breed_nested_path("renegade", breed_name)
        if mod.can_get(path) then return path end
    end

    if mod.starts_with(breed_name, "companion_") then
        local path = _breed_nested_path("companion", breed_name)
        if mod.can_get(path) then return path end
    end

    if breed_name == "attack_valkyrie" then
        local path = _breed_nested_path("valkyrie", breed_name)
        if mod.can_get(path) then return path end
    end

    return nil
end

local function _is_nested_breed_path(breed_name, breed_path)
    return type(breed_path) == "string" and breed_path ~= "" and breed_path ~= _breed_root_path(breed_name)
end

local function _resolve_breed_sounds_path(breed_name, breed_path)
    if type(breed_path) ~= "string" or breed_path == "" then
        return nil
    end

    local sounds_path = breed_path:gsub("_breed$", "_sounds")
    if sounds_path ~= breed_path and mod.can_get(sounds_path) then
        return sounds_path
    end

    local root_sounds_path = ("scripts/settings/breed/breeds/%s_sounds"):format(breed_name)
    if mod.can_get(root_sounds_path) then
        return root_sounds_path
    end

    return nil
end

local function _sorted_sound_event_list_from_table(events_tbl)
    local out = {}
    local out_len = 0
    local seen = {}

    if type(events_tbl) == "table" then
        for _, event_name in pairs(events_tbl) do
            if type(event_name) == "string" and event_name ~= "" and not seen[event_name] then
                seen[event_name] = true
                out_len = out_len + 1
                out[out_len] = event_name
            end
        end
    end

    table.sort(out)
    return out
end

local function _push_unique_string(dst, dst_len, seen, value)
    if type(value) == "string" and value ~= "" and not seen[value] then
        dst_len = dst_len + 1
        dst[dst_len] = value
        seen[value] = true
    end

    return dst_len
end

local function _breed_label(breed_data)
    if type(breed_data) ~= "table" or type(breed_data.display_name) ~= "string" then
        return nil
    end
    return mod.try_localize_loc_key(breed_data.display_name)
end

local function _enemy_tag_aliases_for_breed_name(breed_name)
    if type(breed_name) ~= "string" or breed_name == "" then
        return nil
    end

    local aliases = {
        breed_name,
    }
    local alias_len = 1
    local alias_seen = {
        [breed_name] = true,
    }

    if breed_name == "chaos_ogryn_executor" then
        alias_len = _push_unique_string(aliases, alias_len, alias_seen, "renegade_executor")
    elseif breed_name == "chaos_ogryn_houndmaster" then
        alias_len = _push_unique_string(aliases, alias_len, alias_seen, "enemy_hound_master")
    end

    for enemy_tag, mapped_breed_name in pairs(ENEMY_TAG_ALIASES) do
        if mapped_breed_name == breed_name then
            alias_len = _push_unique_string(aliases, alias_len, alias_seen, enemy_tag)
        end
    end

    if alias_len <= 0 then
        return nil
    end

    table.sort(aliases)

    return aliases
end

local function _push_group_lookup_aliases(group_lookup, group_key, aliases)
    if type(group_lookup) ~= "table" or type(group_key) ~= "string" or group_key == "" or type(aliases) ~= "table" then
        return
    end

    local count = #aliases

    for i = 1, count do
        local alias = aliases[i]
        if type(alias) == "string" and alias ~= "" then
            group_lookup[alias] = group_key
        end
    end
end

local function _add_group_sound_event(group, event_name)
    local sound_events = group and group.sound_events

    if type(sound_events) ~= "table" then
        return
    end

    local seen = {}
    local sound_event_count = #sound_events

    for i = 1, sound_event_count do
        seen[sound_events[i]] = true
    end

    _push_unique_string(sound_events, sound_event_count, seen, event_name)
    table.sort(sound_events)
end

local function _add_hardcoded_breed_sound_event(breed_groups, breed_sound_event_to_groups, breed_member_to_group,
                                                breed_name, event_name)
    local group_key = breed_member_to_group[breed_name]

    if type(group_key) ~= "string" or group_key == "" then
        return
    end

    local event_groups = breed_sound_event_to_groups[event_name]

    if not event_groups then
        event_groups = {}
        breed_sound_event_to_groups[event_name] = event_groups
    end

    event_groups[group_key] = true

    _add_group_sound_event(breed_groups[group_key], event_name)
end

-- A breed whose dialogue voices all belong to one higher-ranked NPC group
-- must not generate a competing breed setting. Mixed-voice breeds are left
-- intact; their higher-ranked profiles are still routed by voice at runtime.
local function _promoted_breed_voice(breed_name, D)
    local entry = DialogueBreedSettings[breed_name]
    if type(entry) ~= "table" or entry.dialogue_memory_faction_name ~= "enemy" then
        return nil
    end

    local voices = entry.wwise_voices
    if type(voices) ~= "table" or #voices == 0 then return nil end

    local representative, target_group
    for i = 1, #voices do
        local voice = voices[i]
        if type(voice) ~= "string" or voice == "" then return nil end
        local identity = mod.zipit2_voice_identity(voice)
        local major_key = identity and D.major_identity_to_group and D.major_identity_to_group[identity]
        local minor_key = identity and D.minor_identity_to_group and D.minor_identity_to_group[identity]
        local key = major_key and ("major__" .. major_key) or minor_key and ("minor__" .. minor_key)
        if not key or (target_group and target_group ~= key) then return nil end
        target_group = key
        representative = representative or voice
    end

    return representative
end

mod.zipit2_build_breeds = function(D)
    do
        local breed_groups = {}
        local breed_classes_set = {}
        local breed_sound_event_to_groups = {}
        local breed_label_groups = {}
        local breed_member_to_group = {}
        local breed_enemy_tag_to_group = {}
        local breed_member_higher_voice = {}
        local breed_promoted_sound_event_to_voices = {}

        for breed_name, breed_data in pairs(Breeds or {}) do
            if type(breed_name) == "string" and type(breed_data) == "table" then
                local promoted_voice = _promoted_breed_voice(breed_name, D)
                if promoted_voice then
                    breed_member_higher_voice[breed_name] = promoted_voice
                end
                local breed_path = _resolve_breed_resource_path(breed_name)

                -- Dialogue-only routing is insufficient for enemy voices:
                -- their _sounds tables can also contain vocalizations. Transfer
                -- vce_* events to the promoted setting without transferring
                -- footsteps, weapon noises, and other gameplay SFX.
                if promoted_voice and _is_nested_breed_path(breed_name, breed_path) then
                    local sounds_path = _resolve_breed_sounds_path(breed_name, breed_path)
                    local sound_data = sounds_path and mod.try_require(sounds_path)
                    local events = sound_data and sound_data.events or {}
                    for event_key, event_name in pairs(events) do
                        if type(event_key) == "string" and event_key:sub(1, 4) == "vce_"
                            and type(event_name) == "string" and event_name ~= "" then
                            local owners = breed_promoted_sound_event_to_voices[event_name]
                            if not owners then
                                owners = {}
                                breed_promoted_sound_event_to_voices[event_name] = owners
                            end
                            owners[promoted_voice] = true
                        end
                    end
                end

                if not promoted_voice and _is_nested_breed_path(breed_name, breed_path) then
                    local label = _breed_label(breed_data)

                    if label then
                        local sounds_path = _resolve_breed_sounds_path(breed_name, breed_path)
                        local sound_data = sounds_path and mod.try_require(sounds_path) or nil
                        local sound_events = _sorted_sound_event_list_from_table(sound_data and sound_data.events or nil)
                        local bucket = breed_label_groups[label]

                        if not bucket then
                            bucket = {
                                label = label,
                                breed_names = {},
                                breed_names_len = 0,
                                breed_name_set = {},
                                sound_events = {},
                                sound_events_len = 0,
                                sound_event_set = {},
                            }
                            breed_label_groups[label] = bucket
                        end

                        bucket.breed_names_len = _push_unique_string(
                            bucket.breed_names,
                            bucket.breed_names_len,
                            bucket.breed_name_set,
                            breed_name
                        )

                        local event_count = #sound_events
                        for i = 1, event_count do
                            bucket.sound_events_len = _push_unique_string(
                                bucket.sound_events,
                                bucket.sound_events_len,
                                bucket.sound_event_set,
                                sound_events[i]
                            )
                        end
                    end
                end
            end
        end

        for _, bucket in pairs(breed_label_groups) do
            local breed_names = bucket.breed_names
            local sound_events = bucket.sound_events

            table.sort(breed_names)
            table.sort(sound_events)

            local group_key = breed_names[1]

            if group_key then
                local enemy_tag_aliases = {}
                local enemy_tag_aliases_len = 0
                local enemy_tag_alias_seen = {}

                local breed_name_count = #breed_names
                for i = 1, breed_name_count do
                    local breed_name = breed_names[i]
                    local aliases = _enemy_tag_aliases_for_breed_name(breed_name)

                    if type(aliases) == "table" then
                        local alias_count = #aliases

                        for j = 1, alias_count do
                            enemy_tag_aliases_len = _push_unique_string(
                                enemy_tag_aliases,
                                enemy_tag_aliases_len,
                                enemy_tag_alias_seen,
                                aliases[j]
                            )
                        end
                    end
                end

                table.sort(enemy_tag_aliases)

                local group = {
                    label = bucket.label,
                    breed_name = group_key,
                    breed_names = breed_names,
                    sound_events = sound_events,
                    enemy_tag_aliases = enemy_tag_aliases,
                }

                breed_groups[group_key] = group
                breed_classes_set[group_key] = true

                _push_group_lookup_aliases(breed_member_to_group, group_key, breed_names)
                _push_group_lookup_aliases(breed_enemy_tag_to_group, group_key, enemy_tag_aliases)
                breed_member_to_group[group_key] = group_key
                breed_enemy_tag_to_group[group_key] = group_key

                local event_count = #sound_events
                for i = 1, event_count do
                    local event_name = sound_events[i]
                    local event_groups = breed_sound_event_to_groups[event_name]

                    if not event_groups then
                        event_groups = {}
                        breed_sound_event_to_groups[event_name] = event_groups
                    end

                    event_groups[group_key] = true
                end
            end
        end

        -- Ensure hardcoded effect-template events are mapped, as they may not exist in the breed's _sounds.lua resource.
        _add_hardcoded_breed_sound_event(
            breed_groups,
            breed_sound_event_to_groups,
            breed_member_to_group,
            "chaos_daemonhost",
            "wwise/events/minions/play_enemy_daemonhost_ambience_idle"
        )

        -- These mutant sounds are triggered outside cultist_mutant_sounds.lua, so they have to be
        -- mapped manually. Do not block the matching charge stop event: it is needed to terminate
        -- any loop that started before the setting changed.
        for i = 1, #MUTANT_HARDCODED_SOUND_EVENTS do
            _add_hardcoded_breed_sound_event(
                breed_groups,
                breed_sound_event_to_groups,
                breed_member_to_group,
                "cultist_mutant",
                MUTANT_HARDCODED_SOUND_EVENTS[i]
            )
        end

        local breed_keys = mod.sorted_list_from_set(breed_classes_set)
        table.sort(breed_keys, function(a, b)
            local la = (breed_groups[a] and breed_groups[a].label) or a
            local lb = (breed_groups[b] and breed_groups[b].label) or b
            if la ~= lb then return la < lb end
            return a < b
        end)

        D.breed_groups = breed_groups
        D.breed_classes_set = breed_classes_set
        D.breed_classes = breed_keys
        D.breed_group_keys = breed_keys
        D.breed_sound_event_to_groups = breed_sound_event_to_groups
        D.breed_member_to_group = breed_member_to_group
        D.breed_enemy_tag_to_group = breed_enemy_tag_to_group
        D.breed_member_higher_voice = breed_member_higher_voice
        D.breed_promoted_sound_event_to_voices = breed_promoted_sound_event_to_voices
    end
end
