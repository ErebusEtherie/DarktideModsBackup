local mod = get_mod("ZipIt2"); if not mod then return end

local DialogueBreedSettings = require("scripts/settings/dialogue/dialogue_breed_settings")
local SpeakerVoiceSettings = mod.try_require("scripts/settings/dialogue/dialogue_speaker_voice_settings") or {}
local type, string, pairs, table = type, string, pairs, table
local SPEAKER_NAME_FIELDS = { "full_name", "short_name", "display_name", "name" }

local function _expand_wwise_voices(wwise_voices)
    local voices, seen = {}, {}
    if type(wwise_voices) ~= "table" then return voices end

    for i = 1, #wwise_voices do
        local entry = wwise_voices[i]
        if type(entry) == "string" then
            for token in string.gmatch(entry, "[^,]+") do
                local voice = mod.trim(token)
                if voice ~= "" and voice ~= "voice_preview" and not seen[voice] then
                    seen[voice] = true
                    voices[#voices + 1] = voice
                end
            end
        end
    end
    return voices
end

local function _best_voice_for_group(root, voices)
    local sorted = {}
    for voice in pairs(voices) do
        sorted[#sorted + 1] = voice
    end

    -- Prefer a current voice over its historical counterpart for display names.
    table.sort(sorted, function(a, b)
        local a_past = mod.starts_with(a, "past_")
        local b_past = mod.starts_with(b, "past_")
        if a_past ~= b_past then return not a_past end

        -- Real class profiles should win over special routing aliases such as
        -- 'fx', which the game uses for training_ground_psyker_a.
        local a_canonical = a == root or mod.starts_with(a, root .. "_")
        local b_canonical = b == root or mod.starts_with(b, root .. "_")
        if a_canonical ~= b_canonical then return a_canonical end
        return a < b
    end)

    for i = 1, #sorted do
        local voice = sorted[i]
        local settings = SpeakerVoiceSettings[voice]
        if type(settings) == "table" then
            for j = 1, #SPEAKER_NAME_FIELDS do
                local label = mod.try_localize_loc_key(settings[SPEAKER_NAME_FIELDS[j]])
                if label then return voice, label end
            end
        end
    end

    return sorted[1], nil
end

local function _short_label(voice, fallback)
    local entry = SpeakerVoiceSettings[voice]
    if type(entry) == "table" then
        return mod.try_localize_loc_key(entry.short_name) or fallback
    end
    return fallback
end

local function _sorted_group_keys(groups)
    local keys = {}
    for key in pairs(groups) do
        keys[#keys + 1] = key
    end
    table.sort(keys, function(a, b)
        local la, lb = groups[a].label or a, groups[b].label or b
        if la ~= lb then return la < lb end
        return a < b
    end)
    return keys
end

local function _major_roots_from_overrides()
    local MissionGiverVoSettings = mod.try_require("scripts/settings/dialogue/mission_giver_vo_settings") or {}
    local overrides = MissionGiverVoSettings.overrides
    local roots, profiles = {}, {}

    local function add_profile(voice)
        if type(voice) ~= "string" or voice == "" or voice == "none" then return end
        local root = mod.zipit2_voice_identity(voice)
        if root then
            roots[root] = true
            profiles[mod.strip_past_prefix(voice)] = true
        end
    end

    if type(overrides) == "table" then
        for key, value in pairs(overrides) do
            add_profile(key)
            add_profile(value)
        end
    end

    -- Original non-override mission-giver exception, preserved as a family.
    add_profile("travelling_salesman_a")

    return roots, profiles
end

mod.zipit2_build_npcs = function(D)
    local player_set = D.player_voice_set or {}
    local player_roots = {}
    for voice in pairs(player_set) do
        local root = mod.zipit2_voice_identity(voice)
        if root then player_roots[root] = true end
    end

    local major_roots, major_profiles = _major_roots_from_overrides()
    local identities = {}

    -- First collect all possible voice identities. No category wins because it
    -- happened to be enumerated first, and a 'past' dialogue class never owns
    -- the identity of the NPC voices listed within it.
    for class_name, entry in pairs(DialogueBreedSettings or {}) do
        if type(class_name) == "string" and type(entry) == "table" then
            local faction = entry.dialogue_memory_faction_name
            if faction == "npc" or faction == "mission_giver" or faction == "enemy" then
                local voices = _expand_wwise_voices(entry.wwise_voices)
                for i = 1, #voices do
                    local voice = voices[i]
                    local root = mod.zipit2_voice_identity(voice)
                    if root and not player_set[voice] and not player_set[mod.strip_past_prefix(voice)]
                        and not player_roots[root] then
                        local identity = identities[root]
                        if not identity then
                            identity = { voices = {}, classes = {}, has_npc = false,
                                has_mission_giver = false, has_enemy = false }
                            identities[root] = identity
                        end
                        identity.voices[voice] = true
                        if faction == "npc" then
                            identity.has_npc = true
                        elseif faction == "mission_giver" then
                            identity.has_mission_giver = true
                        else
                            identity.has_enemy = true
                        end
                        identity.classes[class_name] = true
                    end
                end
            end
        end
    end

    -- Major > minor > breed. One-letter suffixes (a through z) and past_ are
    -- stripped by zipit2_voice_identity, so the decision applies to the family.
    local major_groups, minor_roots = {}, {}
    local major_voice_to_class, minor_voice_to_group = {}, {}
    local major_identity_to_group, minor_identity_to_group = {}, {}
    local voice_rank_by_identity = {}

    for root, identity in pairs(identities) do
        if major_roots[root] and (identity.has_npc or identity.has_mission_giver) then
            voice_rank_by_identity[root] = "major"
            major_identity_to_group[root] = root
            local voices = {}
            for voice in pairs(identity.voices) do
                voices[#voices + 1] = voice
                major_voice_to_class[voice] = root
            end
            table.sort(voices)
            local best, label = _best_voice_for_group(root, identity.voices)
            major_groups[root] = {
                voices = voices,
                source_classes = identity.classes,
                label = label or (best and mod.speaker_label(best)) or root,
                short_label = best and _short_label(best, label or root) or root,
            }
        elseif identity.has_npc then
            voice_rank_by_identity[root] = "minor"
            minor_roots[root] = identity
        elseif identity.has_enemy then
            voice_rank_by_identity[root] = "breed"
        end
    end

    -- Group minor NPCs by identity first, then preserve ZipIt2's existing
    -- merging of different identities that have the same localized name.
    local label_buckets = {}
    for root, identity in pairs(minor_roots) do
        local _, label = _best_voice_for_group(root, identity.voices)
        if label then
            local bucket = label_buckets[label]
            if not bucket then
                bucket = { roots = {}, voices = {} }
                label_buckets[label] = bucket
            end
            bucket.roots[#bucket.roots + 1] = root
            for voice in pairs(identity.voices) do
                bucket.voices[voice] = true
            end
        end
    end

    local minor_groups = {}
    for label, bucket in pairs(label_buckets) do
        table.sort(bucket.roots)
        local key = bucket.roots[1]
        local voices = {}
        for voice in pairs(bucket.voices) do
            voices[#voices + 1] = voice
            minor_voice_to_group[voice] = key
        end
        for i = 1, #bucket.roots do
            minor_identity_to_group[bucket.roots[i]] = key
        end
        table.sort(voices)
        minor_groups[key] = { label = label, voices = voices }
    end

    local major_classes_set = {}
    for key in pairs(major_groups) do major_classes_set[key] = true end
    local minor_classes_set = {}
    for key in pairs(minor_groups) do minor_classes_set[key] = true end

    D.major_groups = major_groups
    D.major_classes_set = major_classes_set
    D.major_classes = _sorted_group_keys(major_groups)
    D.major_group_keys = D.major_classes
    D.major_voice_to_class = major_voice_to_class
    D.major_identity_to_group = major_identity_to_group
    D.major_voice_profile_set = major_profiles

    D.minor_groups = minor_groups
    D.minor_classes_set = minor_classes_set
    D.minor_classes = _sorted_group_keys(minor_groups)
    D.minor_group_keys = D.minor_classes
    D.minor_voice_to_group = minor_voice_to_group
    D.minor_identity_to_group = minor_identity_to_group
    D.voice_rank_by_identity = voice_rank_by_identity
end
