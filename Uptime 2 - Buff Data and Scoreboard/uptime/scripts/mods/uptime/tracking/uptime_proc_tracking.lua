-- File: uptime/scripts/mods/uptime/tracking/uptime_proc_tracking.lua
local mod = get_mod("uptime"); if not mod then return end

local BuffTemplates = mod:original_require("scripts/settings/buff/buff_templates")
local BuffClasses = mod:original_require("scripts/settings/buff/buff_classes")
local PROC_EVENTS_STRIDE = mod:original_require("scripts/settings/buff/buff_settings").proc_events_stride
local PlayerTalents = mod:original_require("scripts/utilities/player_talents/player_talents")
local talent_lib = mod:io_dofile("uptime/scripts/mods/uptime/libs/talents")
if not mod.get_proc_talent_icon_data then
    mod:io_dofile("uptime/scripts/mods/uptime/libs/proc_talent_icons")
end

-- Count the grant of this reward, not the parent listener's individual hits
-- or the reward's subsequent on_reload proc. Other talents are discovered.
local overrides = {
    ogryn_multi_hits_grant_reload_speed = {
        reward = "ogryn_increased_reload_speed_on_multiple_hits_effect",
        controller = "ogryn_increased_reload_speed_on_multiple_hits",
    },
}

-- Count ammo procs only while the local player's ranged reserve is below
-- the threshold. The Broker fills to its threshold on the first qualifying kill.
local ammo_proc_thresholds = {
    veteran_survivalist_passive = 1,
    veteran_aura_gain_ammo_on_elite_kill = 1,
    veteran_aura_gain_ammo_on_elite_kill_improved = 1,
    broker_passive_low_ammo_regen = 0.2,
}

-- Classify the native effect buff, not its talent ID: the names can differ.
-- Only restoration procs are filtered. Timed/stack rewards, other gameplay
-- benefits and effects aimed at other players are left to existing tracking.
-- Existing controller exclusions and uptime eligibility still take precedence.
local STAMINA = "stamina"
local TOUGHNESS = "toughness"
local BOTH = "stamina_and_toughness"
local restoration_resources = {
    adamant_charge_toughness_buff = BOTH,
    adamant_close_kills_restore_toughness = TOUGHNESS,
    adamant_staggers_replenish_toughness = TOUGHNESS,
    adamant_restore_toughness_to_allies_on_combat_ability = TOUGHNESS,
    adamant_sprinting_sliding_kills = STAMINA,
    broker_passive_restore_toughness_on_close_ranged_kill = TOUGHNESS,
    broker_passive_restore_toughness_on_weakspot_kill = TOUGHNESS,
    broker_passive_stamina_on_successful_dodge = STAMINA,
    cryptic_discharge_toughness = TOUGHNESS,
    cryptic_weakspot_kills_restore_toughness = TOUGHNESS,
    cryptic_successful_dodge_stamina = STAMINA,
    cryptic_coherency_toughness_on_ability = TOUGHNESS,
    ogryn_heavy_hits_toughness = TOUGHNESS,
    ogryn_multiple_enemy_heavy_hits_restore_toughness = TOUGHNESS,
    ogryn_bull_rush_hits_replenish_toughness = TOUGHNESS,
    ogryn_multiple_staggers_restore_stamina = STAMINA,
    psyker_toughness_on_warp_kill = TOUGHNESS,
    psyker_toughness_on_warp_generation = TOUGHNESS,
    psyker_toughness_on_vent = TOUGHNESS,
    psyker_aura_toughness_on_ally_knocked_down = TOUGHNESS,
    veteran_all_kills_replenish_bonus_toughness = TOUGHNESS,
    veteran_stamina_on_ranged_dodges = STAMINA,
    zealot_toughness_on_heavy_kills = TOUGHNESS,
    zealot_toughness_on_ranged_kill = TOUGHNESS,
    zealot_toughness_on_dodge = TOUGHNESS,
    zealot_multihits_restore_stamina = STAMINA,
    zealot_melee_crits_restore_stamina = STAMINA,
}

-- These two pure restoration controllers also listen to events that do not
-- themselves restore a resource. Limit their local batch counts accordingly.
local restoration_event_rules = {
    adamant_charge_toughness_buff = "on_lunge_end",
    psyker_toughness_on_vent = "on_warp_charge_changed",
}

-- These native callbacks perform an additional trigger check inside proc_func,
-- or only record statistics. The engine return value cannot distinguish their
-- rejected events from actual activations. Leave them out until an effect-level
-- detector exists. This is an exception list, not an allowlist of talents.
local excluded_controllers = {
    adamant_grenade_cluster_kills_tracking_buff = true,
    adamant_staggers_replenish_toughness = true,
    adamant_dog_attacks_electrocute = true,
    adamant_dog_pounces_bleed_nearby = true,
    adamant_dog_applies_brittleness = true,
    cryptic_arc_grenades_weapon_malfunction = true,
    cryptic_servo_skull_order = true,
    ogryn_taunt_staggers_reduce_cooldown = true,
    ogryn_heavy_hits_toughness = true,
    ogryn_multiple_enemy_heavy_hits_restore_toughness = true,
    ogryn_blocking_ranged_taunts = true,
    ogryn_heavy_attacks_bleed = true,
    ogryn_bull_rush_hits_replenish_toughness = true,
    ogryn_frag_bomb_bleed = true,
    ogryn_box_bleed = true,
    ogryn_explosions_burn = true,
    ogryn_multiple_staggers_restore_stamina = true,
    psyker_toughness_on_warp_generation = true,
    psyker_elite_kills_add_warpfire = true,
    psyker_shield_stun_passive = true,
    psyker_aura_souls_on_kill = true,
    psyker_boost_allies_passing_through_force_field = true,
    psyker_damage_to_peril_conversion = true,
    veteran_frag_grenade_bleed = true,
    veteran_buffs_after_combat_ability = true,
    veteran_aura_gain_grenade_on_elite_kill = true,
    veteran_share_toughness_gained = true,
    zealot_multihits_restore_stamina = true,
}

local eligible_proc_buffs = {}
local eligible_reward_buffs = {}
local suppressed_buffs = {}
local tracked_procs = {}
local selected = {}
local selected_by_definition = {}
local direct_templates = {}
local candidates = {}
local has_uptime = {}
local rpc_times = setmetatable({}, { __mode = "k" })
local indexed_player
local indexed = false
local tracking = false
local tracking_start

local function clear_index()
    table.clear(eligible_proc_buffs)
    table.clear(eligible_reward_buffs)
    table.clear(suppressed_buffs)
    table.clear(selected)
    table.clear(selected_by_definition)
    table.clear(direct_templates)
    table.clear(candidates)
    table.clear(has_uptime)
    table.clear(rpc_times)
    indexed_player = nil
    indexed = false
end

local function is_talent_category(template)
    return template.buff_category == "talents" or template.buff_category == "talents_secondary"
end

local function has_trackable_effect(template)
    if not template or not is_talent_category(template) or not template.hud_icon
        or template.hud_icon == "" then
        return false
    end

    -- A plain cooldown indicator isn't the uptime of an instantaneous effect.
    -- Otherwise match the existing HUD tracker conservatively: even permanent
    -- conditional or stack buffs may have useful uptime.
    if template.class_name == "proc_buff" and template.cooldown_duration
        and not template.duration and not template.active_duration
        and not template.always_show_in_hud and not template.check_active_func
        and not template.stat_buffs and not template.conditional_stat_buffs
        and not template.proc_stat_buffs and not template.proc_keywords
        and not template.keywords and not template.max_stacks then
        return false
    end

    return true
end

local function register_direct(talent_id, names)
    if type(names) == "string" then
        -- Ambiguous shared root: don't attribute its activations to either talent.
        local existing = direct_templates[names]
        if existing == nil then
            direct_templates[names] = talent_id
        elseif existing ~= talent_id then
            direct_templates[names] = false
        end
    elseif type(names) == "table" then
        for _, name in pairs(names) do
            if type(name) == "string" then
                register_direct(talent_id, name)
            end
        end
    end
end

local function is_proc_candidate(template)
    -- Only the standard ProcBuff contract (and its server-only subclass) has
    -- the successful-event-count return value used by our hook. Parent/meta
    -- listeners and arbitrary subclass implementations aren't assumed to do so.
    return not excluded_controllers[template.name]
        and not string.match(template.name, "_tracking_buff$")
        and not template.is_negative
        and (template.class_name == "proc_buff" or template.class_name == "server_only_proc_buff")
        and type(template.proc_events) == "table" and next(template.proc_events) ~= nil
        and (template.proc_func or template.specific_proc_func)
        and not template.duration and not template.active_duration
end

local function build_index(player)
    if indexed and indexed_player == player then
        return true
    end
    local profile = player and player:profile()
    local archetype = profile and profile.archetype
    local definitions = type(archetype) == "table" and archetype.talents
    if not definitions or (type(profile.talents) ~= "table" and type(profile.selected_nodes) ~= "table") then
        return false
    end

    clear_index()
    local _, profile_talents = mod.get_profile_talent_data(profile)
    -- PlayerTalents mutates its destination, so never pass the profile's table.
    for id, data in pairs(profile_talents) do
        if definitions[id] and type(data) == "table" and (data.tier or 0) > 0 then
            selected[id] = { tier = data.tier, target_slot = data.target_slot, node_name = data.node_name }
        end
    end
    PlayerTalents.add_archetype_base_talents(archetype, selected)

    for id in pairs(selected) do
        local definition = definitions[id]
        if definition then
            selected_by_definition[definition] = id
            local passive, coherency = definition.passive, definition.coherency
            register_direct(id, passive and passive.buff_template_name)
            register_direct(id, coherency and coherency.buff_template_name)
        end
    end

    -- Scan the existing native buff table once, retaining associations ONLY
    -- for this player's selected/innate talents. No global proc index.
    for name, template in pairs(BuffTemplates) do
        local direct_id = direct_templates[name]
        local id = direct_id or (is_talent_category(template)
            and selected_by_definition[talent_lib.get_talent_for_buff(template)])
        if id then
            local child = template.child_buff_template
            if has_trackable_effect(template) or (type(child) == "string" and has_trackable_effect(BuffTemplates[child])) then
                has_uptime[id] = true
            end
            -- Check explicit secondary talent associations for reward buffs as
            -- well. The existing mapper resolves the primary association.
            local related = template.related_talents
            if has_trackable_effect(template) and type(related) == "table" and #related > 1 then
                for i = 1, #related do
                    if selected[related[i]] then has_uptime[related[i]] = true end
                end
            end
            -- Only the actual equipped root is eligible automatically. A
            -- related child listener must not count the same activation twice.
            if direct_id and is_proc_candidate(template) then
                local previous = candidates[id]
                candidates[id] = previous == nil and name or false
            end
        end
    end

    for id in pairs(selected) do
        local definition = definitions[id]
        local override = overrides[id]
        local candidate = candidates[id]
        if definition and (override or (candidate and not has_uptime[id])) then
            local node_name = selected[id].node_name
            local icon, gradient = mod.get_proc_talent_icon_data(archetype, id, definition, node_name)
            local info = {
                id = id, icon = icon, gradient_map = gradient, node_name = node_name,
                ammo_threshold = ammo_proc_thresholds[id],
                fills_ammo_threshold = id == "broker_passive_low_ammo_regen",
                restoration_resource = candidate and restoration_resources[candidate],
                restoration_event = candidate and restoration_event_rules[candidate],
            }
            if type(icon) == "string" and icon ~= "" then
                if override and BuffTemplates[override.reward] then
                    eligible_reward_buffs[override.reward] = info
                    suppressed_buffs[override.reward] = true
                    suppressed_buffs[override.controller] = true
                elseif candidate and not has_uptime[id] then
                    eligible_proc_buffs[candidate] = info
                    suppressed_buffs[candidate] = true
                end
            end
        end
    end

    indexed_player = player
    indexed = true
    return true
end

local function local_player()
    local manager = Managers.player
    return manager and manager:local_player_safe(1)
end

local function is_local_buff(buff)
    local context = buff and buff._template_context
    if not context or not context.is_local_unit then return false end
    -- During initial construction player.player_unit may not yet be assigned.
    -- The context identifies the local player; owner_unit filters allied auras.
    local player = indexed_player or local_player()
    return player and context.player == player
        and (not context.owner_unit or context.owner_unit == context.unit)
end

local function ready_for_buff(buff)
    if not tracking or not is_local_buff(buff) then return false end
    return build_index(buff._template_context.player)
end

local function is_replaying(buff)
    local context = buff._template_context
    local extension = context.buff_extension
    local buff_context = extension and extension._buff_context
    if buff_context and buff_context.undergoing_server_correction then return true end
    if not context.is_server and context.unit then
        local unit_data = ScriptUnit.has_extension(context.unit, "unit_data_system")
        return unit_data and unit_data.is_resimulating
    end
    return false
end

local function record(info, template_name, count, source)
    if count <= 0 then return end
    local now = mod:now()
    if now < tracking_start then return end
    local key = "proc:" .. info.id
    local entry = tracked_procs[key]
    if not entry then
        entry = {
            name = info.id,
            talent_id = info.id,
            template_name = template_name,
            category = "talents",
            tracking_type = "proc",
            icon = info.icon,
            gradient_map = info.gradient_map,
            talent_node_name = info.node_name,
            related_talents = { info.id },
            events = {},
        }
        tracked_procs[key] = entry
    end
    local events = entry.events
    -- One event per batch; count preserves multiple successes in one update.
    events[#events + 1] = { type = "proc", time = now, count = count, source = source }
end

function mod:start_proc_tracking()
    clear_index()
    tracked_procs = {}
    tracking_start = mod:now()
    tracking = true
    local player = local_player()
    if player then build_index(player) end
end

function mod:end_proc_tracking(buffs)
    tracking = false
    for key, entry in pairs(tracked_procs) do buffs[key] = entry end
    tracked_procs = {}
    clear_index()
end

function mod.should_ignore_proc_buff(buff)
    if not tracking or (indexed and not suppressed_buffs[buff._template.name]) then return false end
    if not ready_for_buff(buff) then return false end
    return suppressed_buffs[buff._template.name] == true
end

-- Read only for eligible ammo talents. Match the native Broker floor rule;
-- Veteran counts reserve below its normal maximum, irrespective of clip ammo.
local function meets_ammo_threshold(buff, threshold)
    local unit = buff._template_context.unit
    local unit_data = unit and ScriptUnit.has_extension(unit, "unit_data_system")
    local component = unit_data and unit_data:read_component("slot_secondary")
    if not component then return false end

    local max_reserve = component.max_ammunition_reserve
    return max_reserve > 0
        and component.current_ammunition_reserve < math.floor(max_reserve * threshold)
end

-- Use the native fraction and missing-toughness value. No maximum-resource
-- recalculation, persistent polling, or resource queries for unrelated procs.
local function meets_stamina_threshold(unit)
    local unit_data = unit and ScriptUnit.has_extension(unit, "unit_data_system")
    local component = unit_data and unit_data:read_component("stamina")
    return component and component.current_fraction < 1
end

local function meets_toughness_threshold(unit)
    local extension = unit and ScriptUnit.has_extension(unit, "toughness_system")
    return extension and extension:toughness_damage() > 0
end

local function meets_resource_threshold(buff, info)
    if info.ammo_threshold then
        return meets_ammo_threshold(buff, info.ammo_threshold)
    end

    local resource = info.restoration_resource
    local unit = buff._template_context.unit
    if resource == STAMINA then
        return meets_stamina_threshold(unit)
    elseif resource == TOUGHNESS then
        return meets_toughness_threshold(unit)
    elseif resource == BOTH then
        return meets_stamina_threshold(unit) or meets_toughness_threshold(unit)
    end
    return true
end

local function has_matching_proc_event(template, proc_events, num_proc_events)
    local accepted_events = template.proc_events
    for i = 1, num_proc_events * PROC_EVENTS_STRIDE, PROC_EVENTS_STRIDE do
        if accepted_events[proc_events[i]] then return true end
    end
    return false
end

-- Both native event rules have guaranteed proc chance and no cooldown.
-- Count eligible restoration events before native execution mutates its data.
-- The charge controller accumulates qualifying hits and restores both resources
-- on lunge end; hit-only batches and empty charges must not count as procs.
local function restoration_event_limit(buff, event, proc_events, num_proc_events)
    local count = 0
    if event == "on_lunge_end" then
        local data = buff._template_data
        local has_hits = (data and data.hits or 0) > 0
        for i = 1, num_proc_events * PROC_EVENTS_STRIDE, PROC_EVENTS_STRIDE do
            local name = proc_events[i]
            local params = proc_events[i + 1]
            if name == "on_hit" and not has_hits and params then
                local profile = params.damage_profile
                local tags = params.tags
                has_hits = profile and profile.name == "adamant_charge_impact"
                    and tags and (tags.elite or tags.special or tags.monster)
            elseif name == event then
                if has_hits then count = count + 1 end
                has_hits = false
            end
        end
    elseif event == "on_warp_charge_changed" then
        -- The native vent callback restores only for positive percentage_change.
        for i = 1, num_proc_events * PROC_EVENTS_STRIDE, PROC_EVENTS_STRIDE do
            if proc_events[i] == event and proc_events[i + 1].percentage_change > 0 then
                count = count + 1
            end
        end
    end
    return count
end

-- Inspect resources BEFORE the game executes the batch, so an activation that
-- fills them still counts. Non-predicted force-predicted procs with a server
-- notification remain RPC-only.
local function on_update_proc_events(func, self, t, proc_events, num_proc_events, ...)
    local info, event_limit
    if tracking and (not indexed or eligible_proc_buffs[self._template.name])
        and ready_for_buff(self) then
        local candidate = eligible_proc_buffs[self._template.name]
        local context = self._template_context
        local template = self._template
        if candidate and not is_replaying(self) and (context.is_server or template.predicted
            or (template.force_predicted_proc and self:skip_send_active_time_rpc())) then
            if not candidate.ammo_threshold and not candidate.restoration_resource then
                info = candidate
            elseif has_matching_proc_event(template, proc_events, num_proc_events) then
                local event = candidate.restoration_event
                if event then
                    event_limit = restoration_event_limit(self, event, proc_events, num_proc_events)
                end
                if (not event_limit or event_limit > 0) and meets_resource_threshold(self, candidate) then
                    info = candidate
                end
            end
        end
    end

    local activated, procced = func(self, t, proc_events, num_proc_events, ...)
    if info then
        local count = 0
        if procced then
            if event_limit then
                count = math.min(event_limit, procced[info.restoration_event] or 0)
            else
                for _, n in pairs(procced) do count = count + n end
            end
        end
        -- Broker's first successful kill fills reserve to its threshold.
        -- Further successes in this same batch cannot restore more reserve.
        if info.fills_ammo_threshold and count > 1 then count = 1 end
        record(info, self._template.name, count, "local")
    end
    return activated, procced
end

-- Darktide class() copies inherited methods at class creation, rather than
-- dynamically looking them up on the parent. Hook the two native class slots
-- using the same handler; both were loaded by BuffClasses before registration.
mod:hook(BuffClasses.proc_buff, "update_proc_events", on_update_proc_events)
mod:hook(BuffClasses.server_only_proc_buff, "update_proc_events", on_update_proc_events)

-- Server RPC carries one activation time per buff per simulation frame, not
-- the number of successful events. Count only new authoritative frames.
mod:hook_safe("PlayerUnitBuffExtension", "_set_proc_active_start_time", function(self, index, activation_time)
    if not tracking or self._is_server then return end
    local buff = self._buffs_by_index[index]
    if not buff or buff._template.predicted then return end
    if indexed and not eligible_proc_buffs[buff._template.name] then return end
    if not ready_for_buff(buff) then return end
    local info = eligible_proc_buffs[buff._template.name]
    if not info or type(activation_time) ~= "number" or is_replaying(buff) then return end
    local previous = rpc_times[buff]
    if previous and activation_time <= previous then return end
    rpc_times[buff] = activation_time
    -- RPC contains no pre-proc resource values. Use the client's current state.
    -- Remember rejected activations too, so duplicates cannot later be accepted
    -- after the player spends a resource. Event-specific controllers have no
    -- native activation RPC in this source version; a bare RPC cannot tell us
    -- which event occurred if that changes in future.
    if info.restoration_event or ((info.ammo_threshold or info.restoration_resource)
        and not meets_resource_threshold(buff, info)) then return end
    record(info, buff._template.name, 1, "rpc")
end)

-- Actual reward creation, not attempted application or refresh at max stacks.
-- This works for both the host's buff addition and the client's add-buff RPC.
mod:hook_safe("PlayerUnitBuffExtension", "_on_add_buff", function(self, buff)
    if not tracking then return end
    if indexed and not eligible_reward_buffs[buff._template.name] then return end
    if not ready_for_buff(buff) or is_replaying(buff) then return end
    local info = eligible_reward_buffs[buff._template.name]
    if info then record(info, buff._template.name, 1, "reward") end
end)
