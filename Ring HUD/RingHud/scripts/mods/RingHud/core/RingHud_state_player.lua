-- File: RingHud/scripts/mods/RingHud/core/RingHud_state_player.lua
local mod = get_mod("RingHud")
if not mod then return {} end

mod:io_dofile("RingHud/scripts/mods/RingHud/systems/utils")

local Intensity    = mod:io_dofile("RingHud/scripts/mods/RingHud/context/intensity_context")
local RingHudState = {}

local math_clamp   = math.clamp
local math_max     = math.max


-- Only reload actions have a timed reload indicator. Template/action lookup is memoised.
local _reload_kinds = { reload_state = true, reload_shotgun = true }
local _reload_actions = {}
local BAR_RELOAD_MODES = {
    ammo_clip_bar = true,
    ammo_clip_bar_text = true,
    ammo_clip_bar_forecast = true,
    ammo_clip_bar_always = true,
    ammo_clip_bar_text_always = true,
    ammo_clip_bar_forecast_always = true,
    ammo_clip_bar_ads = true,
    ammo_clip_bar_forecast_ads = true,
}
local _weapon_templates
local function _is_reloading(template_name, action_name)
    if not template_name or not action_name then return false end
    local by_action = _reload_actions[template_name]
    if not by_action then
        by_action = {}
        _reload_actions[template_name] = by_action
    end
    if by_action[action_name] == nil then
        _weapon_templates = _weapon_templates or require("scripts/settings/equipment/weapon_templates/weapon_templates")
        local template = _weapon_templates[template_name]
        local action = template and template.actions and template.actions[action_name]
        by_action[action_name] = action ~= nil and _reload_kinds[action.kind] == true
    end
    return by_action[action_name]
end

-- State Tracking for Triggers
local _prev_health_fraction     = -1
local _prev_corruption_fraction = -1
local _prev_reserve_frac        = nil

-- Per-slot weapon template cache, keyed by the inventory component's item name for that slot.
-- After an item change the template is re-read every frame for SLOT_SETTLE_S, because the visual
-- loadout can equip a frame or more after the inventory component updates; then it is reused.
local SLOT_SETTLE_S             = 1.0
local _slot_cache               = {
    slot_secondary        = { item = false, vload = false, settle_until = 0, template = nil },
    slot_pocketable_small = { item = false, vload = false, settle_until = 0, template = nil },
    slot_pocketable       = { item = false, vload = false, settle_until = 0, template = nil },
}

local function _template_for_slot(vload, inv_comp, slot, t)
    local entry = _slot_cache[slot]
    local item  = inv_comp[slot]

    if item ~= entry.item or vload ~= entry.vload then
        entry.item, entry.vload = item, vload
        entry.settle_until      = t + SLOT_SETTLE_S
        entry.template          = vload:weapon_template_from_slot(slot)
    elseif t < entry.settle_until then
        -- Still settling: keep re-reading. (A new mission/respawn brings a new vload, which resets this.)
        entry.template = vload:weapon_template_from_slot(slot)
    end

    return entry.template
end

-- Reusable state table to reduce GC pressure
local _cached_hud_state = {
    gameplay_t                         = 0,
    player_extensions                  = nil,
    unit_data                          = nil,

    triggers                           = {
        recent_health_change = false,
        recent_ammo_reserve_change = false,
    },

    stimm_item_name                    = nil,
    stimm_icon_path                    = nil,
    crate_item_name                    = nil,
    crate_icon_path                    = nil,

    peril_fraction                     = 0,
    is_peril_driven_by_warp            = false,

    stamina_fraction                   = 0,
    reload_progress                    = nil,

    charge_fraction                    = 0,
    charge_system_type                 = nil,
    charge_max_charges                 = 0,
    charge_current_charges             = 0,
    charge_weapon_template_name        = nil,
    charge_weapon_slot                 = nil,
    charge_is_dual_shivs               = false,

    -- Thrust (heavy windup) segmented charge (primary weapon only)
    charge_has_thrust                  = false,
    charge_thrust_stacks               = 0, -- 0..3
    charge_thrust_progress             = 0, -- 0..1 fill of next segment
    charge_thrust_max_stacks           = 3, -- constant for now
    charge_thrust_charge_level         = 0, -- raw 0..1 action_module_charge.charge_level

    latched_dual_shiv_max              = 0,
    latched_dual_shiv_current          = 0,

    dodge_data                         = {
        efficient_dodges_display = 0,
        remaining_efficient      = 0,
    },

    toughness_data                     = { raw_fraction = 0, display_fraction = 0, has_overshield = false },

    health_data                        = {
        current_fraction = 0.5,
        corruption_fraction = 0,
        current_health = 0,
        max_health = 0
    },

    grenade_data                       = {
        current             = 0,
        current_charges     = 0,
        max                 = 0,
        max_charges         = 0,
        live_max            = 0,
        is_regenerating     = false,
        replenish_buff_name = nil,
        max_cooldown        = 0,
        regen_progress      = 0
    },

    ammo_data                          = {
        current_clip                = 0,
        max_clip                    = 0,
        uses_ammo                   = false,
        current_reserve             = 0,
        max_reserve                 = 0,
        wielded_slot_name           = nil,
        weapon_template_name        = nil,
        has_infinite_reserve        = false,
        free_ammunition_transfer    = false,
        uses_weapon_special_charges = false,
        is_needle_pistol            = false,
        special_active              = false,
        lucky_bullet_next           = nil,
        lucky_bullet_chance         = nil,
        lucky_bullet_colour_state   = 0,
        lucky_bullet_guaranteed     = false,
        lucky_bullet_roll_pending   = false,
        lucky_bullet_confirmed      = false,
    },

    most_recent_shot_cost_this_mission = 0,

    timer_data                         = {
        buff_timer_value                 = 0,
        buff_max_duration                = 0,
        ability_cooldown_remaining       = 0,
        is_ability_on_cooldown_for_timer = false,
        max_combat_ability_cooldown      = 0,
    },

    peril_data                         = {
        value                    = 0,
        source                   = "warp",
        other_overheat_fraction  = 0,
        other_overheat_slot_name = nil,
    },

    ability_data                       = {
        remaining_charges  = 0,
        max_charges        = 0,
        remaining_cooldown = 0,
        max_cooldown       = 0,
        paused             = false
    },

    broker_stimm_data                  = {
        is_broker            = false,
        buff_remaining       = 0,
        buff_duration        = 0,
        cooldown_remaining   = 0,
        cooldown_max         = 0,
        chem_stacks          = 0,
        chem_decay_remaining = 0,
    },

    talent_data                        = {
        cooldown_fraction        = 0,
        is_active                = false,
        is_available             = false,
        stacks                   = 0,
        segment_max              = nil,
        mode                     = nil,

        -- Adamant: Terminus Warrant stacks (explicit, so nothing can stick)
        adamant_tw_melee_stacks  = 0,
        adamant_tw_ranged_stacks = 0,
    },

    -- Veteran: Deadshot ADS stamina drain (used by draw/visibility logic elsewhere)
    is_veteran_deadshot_adsing         = false,

    is_music_high_intensity            = false,
    is_high_intensity_timer_active     = false,

    prox_ammo                          = 0,
    prox_healing                       = 0,
    prox_stimm                         = false,
    prox_crate                         = false,

    pocketable_pickup_timer            = 0,
    last_picked_up_pocketable_name     = nil,

    team_average_health_fraction       = 1.0,
    team_average_ammo_fraction         = 1.0,
}

-- ####################################################################################################
-- ## Public Module Functions
-- ####################################################################################################

function RingHudState.get_hud_data_state(ring_hud_instance)
    local hud_state                               = _cached_hud_state

    local gameplay_t                              = (Managers.time and Managers.time:time("gameplay")) or 0
    hud_state.gameplay_t                          = gameplay_t

    -- Reset transient fields
    hud_state.player_extensions                   = nil
    hud_state.unit_data                           = nil
    hud_state.stimm_item_name                     = nil
    hud_state.stimm_icon_path                     = nil
    hud_state.crate_item_name                     = nil
    hud_state.crate_icon_path                     = nil
    hud_state.charge_system_type                  = nil
    hud_state.charge_weapon_template_name         = nil
    hud_state.charge_weapon_slot                  = nil
    hud_state.charge_is_dual_shivs                = false

    hud_state.triggers.recent_health_change       = false
    hud_state.triggers.recent_ammo_reserve_change = false

    -- Reset thrust fields
    hud_state.charge_has_thrust                   = false
    hud_state.charge_thrust_stacks                = 0
    hud_state.charge_thrust_progress              = 0
    hud_state.charge_thrust_max_stacks            = mod.THRUST_MAX_STACKS or 3
    hud_state.charge_thrust_charge_level          = 0

    hud_state.most_recent_shot_cost_this_mission  = 0

    -- Default values (including nested tables, so we never render stale state on early returns)
    hud_state.peril_fraction                      = 0
    hud_state.is_peril_driven_by_warp             = false
    hud_state.stamina_fraction                    = 0
    hud_state.charge_fraction                     = 0
    hud_state.charge_max_charges                  = 0
    hud_state.charge_current_charges              = 0

    do
        local dd                    = hud_state.dodge_data
        dd.efficient_dodges_display = 0
        dd.remaining_efficient      = 0
    end

    do
        local td            = hud_state.toughness_data
        td.raw_fraction     = 0
        td.display_fraction = 0
        td.has_overshield   = false
    end

    do
        local hd               = hud_state.health_data
        hd.current_fraction    = 0
        hd.corruption_fraction = 0
        hd.current_health      = 0
        hd.max_health          = 0
    end

    do
        local gd               = hud_state.grenade_data
        gd.current             = 0
        gd.current_charges     = 0
        gd.max                 = 0
        gd.max_charges         = 0
        gd.live_max            = 0
        gd.is_regenerating     = false
        gd.replenish_buff_name = nil
        gd.max_cooldown        = 0
        gd.regen_progress      = 0
    end

    do
        local ad                       = hud_state.ammo_data
        ad.current_clip                = 0
        ad.max_clip                    = 0
        ad.uses_ammo                   = false
        ad.current_reserve             = 0
        ad.max_reserve                 = 0
        ad.wielded_slot_name           = nil
        ad.weapon_template_name        = nil
        ad.has_infinite_reserve        = false
        ad.free_ammunition_transfer    = false
        ad.uses_weapon_special_charges = false
        ad.is_needle_pistol            = false
        ad.special_active              = false
        ad.lucky_bullet_next           = nil
        ad.lucky_bullet_chance         = nil
        ad.lucky_bullet_colour_state   = 0
        ad.lucky_bullet_guaranteed     = false
        ad.lucky_bullet_roll_pending   = false
        ad.lucky_bullet_confirmed      = false
    end

    do
        local td                            = hud_state.timer_data
        td.buff_timer_value                 = 0
        td.buff_max_duration                = 0
        td.ability_cooldown_remaining       = 0
        td.is_ability_on_cooldown_for_timer = false
        td.max_combat_ability_cooldown      = 0
    end

    do
        local bd                = hud_state.broker_stimm_data
        bd.is_broker            = false
        bd.buff_remaining       = 0
        bd.buff_duration        = 0
        bd.cooldown_remaining   = 0
        bd.cooldown_max         = 0
        bd.chem_stacks          = 0
        bd.chem_decay_remaining = 0
    end

    do
        local tl                    = hud_state.talent_data
        tl.cooldown_fraction        = 0
        tl.is_active                = false
        tl.is_available             = false
        tl.stacks                   = 0
        tl.segment_max              = nil
        tl.mode                     = nil

        tl.adamant_tw_melee_stacks  = 0
        tl.adamant_tw_ranged_stacks = 0
    end

    hud_state.peril_data.value                    = 0
    hud_state.peril_data.source                   = "warp"
    hud_state.peril_data.other_overheat_fraction  = 0
    hud_state.peril_data.other_overheat_slot_name = nil

    hud_state.ability_data.remaining_charges      = 0
    hud_state.ability_data.max_charges            = 0
    hud_state.ability_data.remaining_cooldown     = 0
    hud_state.ability_data.max_cooldown           = 0
    hud_state.ability_data.paused                 = false

    hud_state.reload_progress                     = nil
    hud_state.is_veteran_deadshot_adsing          = false

    local archetype_name                          = mod.get_local_archetype()

    local player                                  = (
        Managers.player
        and Managers.player.local_player_safe
        and Managers.player:local_player_safe(1)
    ) or nil

    local player_unit                             = player and player.player_unit

    local parent_hud                              = ring_hud_instance and ring_hud_instance._parent
    hud_state.player_extensions                   = parent_hud and parent_hud:player_extensions()

    if player_unit and type(mod.talent_update_state) == "function" then
        mod.talent_update_state(player, player_unit, hud_state)
    end

    if not hud_state.player_extensions or not gameplay_t then
        _prev_health_fraction                    = -1
        _prev_corruption_fraction                = -1
        _prev_reserve_frac                       = nil
        hud_state.is_music_high_intensity        = Intensity.high_intensity_active()
        hud_state.is_high_intensity_timer_active = Intensity.is_timer_active()

        return hud_state
    end

    hud_state.unit_data = hud_state.player_extensions.unit_data

    local unit_data_comp_access_point
    local weapon_ext, buff_ext, health_ext, toughness_ext, ability_ext, inv_comp

    if hud_state.unit_data then
        unit_data_comp_access_point = hud_state.unit_data
        weapon_ext                  = hud_state.player_extensions.weapon
        buff_ext                    = hud_state.player_extensions.buff
        health_ext                  = hud_state.player_extensions.health
        toughness_ext               = hud_state.player_extensions.toughness
        ability_ext                 = hud_state.player_extensions.ability
        inv_comp                    = unit_data_comp_access_point:read_component("inventory")
    else
        _prev_health_fraction                    = -1
        _prev_corruption_fraction                = -1
        _prev_reserve_frac                       = nil
        hud_state.is_music_high_intensity        = Intensity.high_intensity_active()
        hud_state.is_high_intensity_timer_active = Intensity.is_timer_active()

        return hud_state
    end

    if not (weapon_ext and buff_ext and health_ext and toughness_ext and ability_ext and inv_comp) then
        _prev_health_fraction                    = -1
        _prev_corruption_fraction                = -1
        _prev_reserve_frac                       = nil
        hud_state.is_music_high_intensity        = Intensity.high_intensity_active()
        hud_state.is_high_intensity_timer_active = Intensity.is_timer_active()

        return hud_state
    end

    local visual_loadout_extension
    local secondary_weapon_template

    if player_unit then
        visual_loadout_extension = hud_state.player_extensions.visual_loadout
            or ScriptUnit.has_extension(player_unit, "visual_loadout_system")

        if visual_loadout_extension and visual_loadout_extension.weapon_template_from_slot then
            secondary_weapon_template = _template_for_slot(visual_loadout_extension, inv_comp, "slot_secondary",
                gameplay_t)

            local stimm_template = _template_for_slot(visual_loadout_extension, inv_comp, "slot_pocketable_small",
                gameplay_t)
            if stimm_template and stimm_template.name then
                hud_state.stimm_item_name = stimm_template.name
                hud_state.stimm_icon_path = stimm_template.hud_icon_small
            end

            local crate_template = _template_for_slot(visual_loadout_extension, inv_comp, "slot_pocketable", gameplay_t)
            if crate_template and crate_template.name then
                hud_state.crate_item_name = crate_template.name
                hud_state.crate_icon_path = crate_template.hud_icon_small
            end
        end
    end

    -- Proximity flags
    hud_state.prox_ammo                    = mod.prox_ammo or 0
    hud_state.prox_healing                 = mod.prox_healing or 0
    hud_state.prox_stimm                   = mod.prox_stimm or false
    hud_state.prox_crate                   = mod.prox_crate or false

    hud_state.team_average_health_fraction = mod.team_average_health_fraction
    hud_state.team_average_ammo_fraction   = mod.team_average_ammo_fraction

    if ring_hud_instance then
        hud_state.pocketable_pickup_timer        = ring_hud_instance._pocketable_pickup_visibility_timer or 0
        hud_state.last_picked_up_pocketable_name = ring_hud_instance._last_picked_up_pocketable_name
    end

    if mod.peril_update_state then
        mod.peril_update_state(unit_data_comp_access_point, inv_comp, weapon_ext, hud_state)
    end

    -- Stamina
    local stamina_comp_data    = unit_data_comp_access_point:read_component("stamina")
    hud_state.stamina_fraction = stamina_comp_data and stamina_comp_data.current_fraction or 0

    if mod.charge_update_state then
        mod.charge_update_state(
            unit_data_comp_access_point,
            inv_comp,
            weapon_ext,
            buff_ext,
            archetype_name,
            gameplay_t,
            hud_state
        )
    end

    -- Dodge
    do
        local dd                    = hud_state.dodge_data
        local max_effective_dodges  = math_max(mod._dodge_max_effective or 0, 0)

        dd.efficient_dodges_display = math.min(
            max_effective_dodges,
            mod.MAX_DODGE_SEGMENTS or 0
        )
        dd.remaining_efficient      = math_max(mod._dodge_effective_left or 0, 0)
    end

    -- Toughness & Health
    if toughness_ext then
        hud_state.toughness_data.raw_fraction     = toughness_ext:current_toughness_percent() or 0
        hud_state.toughness_data.display_fraction = toughness_ext:current_toughness_percent_visual() or 0

        local current_toughness                   = hud_state.toughness_data.raw_fraction
            * (toughness_ext:max_toughness() or 0)

        local visual_max                          = toughness_ext:max_toughness_visual() or 0

        if visual_max > 0 then
            hud_state.toughness_data.has_overshield = current_toughness > visual_max + 5
        end
    end

    if health_ext then
        hud_state.health_data.current_fraction    = health_ext:current_health_percent() or 0
        hud_state.health_data.corruption_fraction =
            math_clamp(health_ext:permanent_damage_taken_percent() or 0, 0, 1)
        hud_state.health_data.current_health      = health_ext:current_health() or 0
        hud_state.health_data.max_health          = health_ext:max_health() or 0

        local current_health                      = hud_state.health_data.current_fraction
        local current_corruption                  = hud_state.health_data.corruption_fraction

        if _prev_health_fraction ~= -1 then
            if math.abs(current_health - _prev_health_fraction) > 0.001
                or math.abs(current_corruption - _prev_corruption_fraction) > 0.001
            then
                hud_state.triggers.recent_health_change = true
            end
        end

        _prev_health_fraction     = current_health
        _prev_corruption_fraction = current_corruption
    end

    mod.grenades_update_state(
        unit_data_comp_access_point,
        ability_ext,
        player_unit,
        hud_state.grenade_data,
        buff_ext,
        gameplay_t
    )

    -- Ability info
    if ability_ext and ability_ext:ability_is_equipped("combat_ability") then
        local remaining_cooldown, max_cooldown, paused =
            mod.ability_cooldown_state(ability_ext, "combat_ability")

        hud_state.ability_data.remaining_cooldown      = remaining_cooldown
        hud_state.ability_data.max_cooldown            = max_cooldown
        hud_state.ability_data.paused                  = paused
        hud_state.ability_data.remaining_charges       =
            ability_ext:remaining_ability_charges("combat_ability") or 0
        hud_state.ability_data.max_charges             =
            ability_ext:max_ability_charges("combat_ability") or 0
    end

    -- Ammo
    do
        local ammo_data = hud_state.ammo_data

        local secondary_comp = unit_data_comp_access_point:read_component("slot_secondary")

        if mod.ammo_clip_update_state then
            hud_state.most_recent_shot_cost_this_mission = mod.ammo_clip_update_state(
                secondary_comp,
                secondary_weapon_template,
                inv_comp,
                ammo_data,
                archetype_name
            ) or 0
        end

        if mod.ammo_reserve_update_state then
            mod.ammo_reserve_update_state(secondary_comp, ammo_data)
        end

        -- Predict for single-round secondary weapons even when their magazine
        -- is empty or stowed; the bar will show a coloured background outline.
        -- Talent ownership is verified in lucky_bullet_update_state.
        if archetype_name == "ogryn" and mod.lucky_bullet_update_state
            and (mod._settings.timer_buff_dropdown == "all"
                or mod._settings.ammo_clip_dropdown ~= "ammo_clip_disabled")
            and ammo_data.uses_ammo == true
            and ammo_data.max_clip == 1 then
            mod.lucky_bullet_update_state(unit_data_comp_access_point, buff_ext, player_unit, ammo_data)
        end

        local max_reserve = tonumber(ammo_data.max_reserve) or 0
        local cur_reserve = tonumber(ammo_data.current_reserve) or 0

        if max_reserve > 0 then
            local reserve_fraction_max = max_reserve

            if ammo_data.free_ammunition_transfer == true then
                reserve_fraction_max = max_reserve + (tonumber(ammo_data.max_clip) or 0)
            end

            local reserve_fraction = math.min(cur_reserve / reserve_fraction_max, 1)

            if _prev_reserve_frac ~= nil
                and math.abs(reserve_fraction - _prev_reserve_frac) > 0.001
            then
                hud_state.triggers.recent_ammo_reserve_change = true
            end

            _prev_reserve_frac = reserve_fraction
        else
            _prev_reserve_frac = nil
        end
    end

    -- ADS stamina drain for Deadshot
    -- Populate progress from the weapon action for the existing ammo-clip ring.
    -- The ammo ring's own visibility rules decide whether to display this progress.
    if unit_data_comp_access_point and mod._settings and BAR_RELOAD_MODES[mod._settings.ammo_clip_dropdown] then
        local wa = unit_data_comp_access_point:read_component("weapon_action")
        if wa and wa.current_action_name ~= "none" and not wa.is_infinite_duration
            and _is_reloading(wa.template_name, wa.current_action_name) then
            local start_t, end_t = wa.start_t, wa.end_t
            if start_t and end_t and end_t > start_t then
                hud_state.reload_progress = math_clamp((gameplay_t - start_t) / (end_t - start_t), 0, 1)
            end
        end
    end

    hud_state.is_veteran_deadshot_adsing = false

    if player and unit_data_comp_access_point then
        local player_profile = player:profile()

        if archetype_name == "veteran"
            and player_profile
            and player_profile.talents
            and player_profile.talents.veteran_ads_drain_stamina
        then
            local alternate_fire =
                unit_data_comp_access_point:read_component("alternate_fire")

            if alternate_fire and alternate_fire.is_active then
                hud_state.is_veteran_deadshot_adsing = true
            end
        end
    end

    -- Buff timers + ability timer
    if player_unit then
        if archetype_name == "broker" and mod.broker_stimm_update_state then
            mod.broker_stimm_update_state(buff_ext, ability_ext, gameplay_t, hud_state.broker_stimm_data)
        end

        if mod.ability_timer_update_state then
            mod.ability_timer_update_state(buff_ext, hud_state)
        end
    end

    hud_state.is_music_high_intensity        = Intensity.high_intensity_active()
    hud_state.is_high_intensity_timer_active = Intensity.is_timer_active()

    hud_state.latched_dual_shiv_max          = mod._latched_dual_shiv_max or 0
    hud_state.latched_dual_shiv_current      = mod._latched_dual_shiv_current or 0

    return hud_state
end

return RingHudState
