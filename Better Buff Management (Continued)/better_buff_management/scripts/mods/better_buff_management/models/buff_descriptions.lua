-- Handwritten tooltip text for buffs the game has no readable description for: debuffs players get
-- from enemies and hazards, plus player states. Numbers come from the vanilla templates named in
-- each comment (scripts/settings/buff/...); "scales with difficulty" means the template holds a
-- per-difficulty power table, so no single number applies. Loaded lazily by models/buff_info.lua.

-- Same value colour as vanilla talent tooltips (TextUtilities.apply_color_to_text markup).
local function v(text)
    local color = Color and Color.ui_terminal and Color.ui_terminal(255, true)
    if type(color) ~= 'table' then
        return text
    end
    return string.format('{#color(%d,%d,%d)}%s{#reset()}', color[2], color[3], color[4], text)
end

local ENEMY = 'Enemy Debuff'
local HAZARD = 'Hazard'
local STATUS = 'Status'

local NO_REGEN = 'No passive Toughness regeneration.'
local ABILITY_TOUGHNESS_ONLY = 'Toughness can only be restored by abilities.'
local OUTLINES_HIDDEN = 'Ally outlines are hidden while inside.'

local function lines(...)
    return table.concat({ ... }, '\n')
end

local function fire_spread(source)
    return {
        title = 'Leaving Fire',
        subtitle = HAZARD,
        description = lines(
            'Just stepped out of ' .. source .. '.',
            'Weapon spread ' .. v('+100%') .. ', fading to normal over ' .. v('1.75s') .. '.'),
    }
end

local function flamer_fire(source)
    return {
        title = 'Burning',
        subtitle = ENEMY,
        description = lines(
            'Standing in ' .. source .. '.',
            'Burning damage every ' .. v('0.35s') .. ', growing up to ' .. v('x3.25') .. ' the longer you stay;',
            'scales with difficulty.',
            NO_REGEN,
            ABILITY_TOUGHNESS_ONLY),
    }
end

local function twin_buildup_note(interval)
    return 'Damage every ' .. v(interval) .. ', ramping up to full over ' .. v('12-20s') .. ' (shorter on higher difficulty).'
end

return {
    -- liquid_area_buff_templates.lua; toxic_gas liquid area (mutator_toxic_gas / mutator_toxic_gas_volumes)
    in_toxic_gas = {
        title = 'Toxic Gas',
        subtitle = HAZARD,
        description = lines(
            'Standing in a toxic gas cloud.',
            'Damage every ' .. v('0.75s') .. ' (' .. v('80%') .. ' of it Corruption); scales with difficulty.',
            NO_REGEN,
            'Toughness replenish ' .. v('+50%') .. '.',
            OUTLINES_HIDDEN),
    },
    -- cultist_grenadier_gas liquid area (Tox Bomber grenade, minion_projectile_templates.lua)
    in_cultist_grenadier_gas = {
        title = 'Tox Bomber Gas',
        subtitle = ENEMY,
        description = lines(
            'Standing in a Tox Bomber gas cloud.',
            'Damage every ' .. v('0.75s') .. ' (' .. v('80%') .. ' of it Corruption); scales with difficulty.',
            NO_REGEN,
            'Toughness replenish ' .. v('-30%') .. '.',
            OUTLINES_HIDDEN),
    },
    -- twin_toxic_gas / twin_gas_phase_toxic_gas / ambush_disappear_toxic_gas / twin_grenade_gas / rotten_armor
    in_twin_toxic_gas = {
        title = 'Toxic Gas',
        subtitle = HAZARD,
        description = lines(
            'Dense toxic gas (Twins fight, their ambush, Rotten Armour).',
            twin_buildup_note('0.25s'),
            'All health damage is Corruption; scales with difficulty.',
            NO_REGEN,
            ABILITY_TOUGHNESS_ONLY,
            OUTLINES_HIDDEN),
    },
    left_twin_toxic_gas = {
        title = 'Toxic Gas (lingering)',
        subtitle = HAZARD,
        description = lines(
            'Lasts ' .. v('0.5s') .. ' after leaving dense toxic gas.',
            'Damage every ' .. v('0.5s') .. '; scales with difficulty.',
            NO_REGEN),
    },
    -- buildup_twin_toxic_gas(_slow) (mutator_toxic_gas_twins)
    in_buildup_twin_toxic_gas = {
        title = 'Toxic Gas (building up)',
        subtitle = HAZARD,
        description = lines(
            'Toxic gas building up during the Twins fight.',
            twin_buildup_note('2s'),
            'All health damage is Corruption; scales with difficulty.',
            NO_REGEN,
            OUTLINES_HIDDEN),
    },
    left_buildup_twin_toxic_gas = {
        title = 'Toxic Gas (lingering)',
        subtitle = HAZARD,
        description = lines(
            'Lasts ' .. v('0.5s') .. ' after leaving building-up toxic gas.',
            'Damage every ' .. v('2s') .. '; scales with difficulty.',
            NO_REGEN),
    },

    -- Fire pools. renegade_grenadier_fire_grenade (Scab Bomber), *_flamer_liquid_paint / *_flamer_backpack
    renegade_grenadier_in_fire_liquid = {
        title = 'Burning',
        subtitle = ENEMY,
        description = lines(
            'Standing in Scab Bomber fire.',
            'Burning damage every ' .. v('0.35s') .. ', growing up to ' .. v('x3.25') .. ' the longer you stay;',
            'scales with difficulty.',
            'Movement speed ' .. v('-20%') .. '.',
            NO_REGEN,
            ABILITY_TOUGHNESS_ONLY),
    },
    cultist_flamer_in_fire_liquid = flamer_fire('Tox Flamer fire'),
    renegade_flamer_in_fire_liquid = flamer_fire('Scab Flamer fire'),
    renegade_grenadier_leaving_liquid_fire_spread_increase = fire_spread('Scab Bomber fire'),
    cultist_flamer_leaving_liquid_fire_spread_increase = fire_spread('Tox Flamer fire'),
    renegade_flamer_leaving_liquid_fire_spread_increase = fire_spread('Scab Flamer fire'),
    -- prop_fire (explosive barrels) and exploded flamer backpacks
    prop_in_liquid_fire_burning_movement_slow = {
        title = 'Burning',
        subtitle = HAZARD,
        description = lines(
            'Standing in fire from an explosion (barrel or flamer backpack).',
            'Burning damage every ' .. v('0.5s') .. ' that ignores Toughness; scales with difficulty.',
            'Movement speed ' .. v('-25%') .. '.'),
    },
    leaving_liquid_fire_spread_increase = fire_spread('fire'),
    -- expeditions_liquid_area_templates.lua promethium (spilled explosive canister)
    promethium_liquid_area = {
        title = 'Burning Promethium',
        subtitle = HAZARD,
        description = lines(
            'Standing in burning promethium.',
            'Burning damage every ' .. v('0.5s') .. '; scales with difficulty.'),
    },

    -- Corruption pools. prop_corruptor (corruptor_settings.lua), prop_filtration_tank / prop_druglab_tank
    prop_in_corruptor_liquid_corruption = {
        title = 'Corruption Pool',
        subtitle = HAZARD,
        description = lines(
            'Standing in a corruptor pool.',
            'Corruption damage every ' .. v('1s') .. ' that ignores Toughness; scales with difficulty.'),
    },
    prop_in_druglab_tank_goo = {
        title = 'Toxic Goo',
        subtitle = HAZARD,
        description = lines(
            'Standing in spilled tank goo.',
            'Corruption damage every ' .. v('1s') .. ' that ignores Toughness; scales with difficulty.'),
    },

    -- Beast of Nurgle (minion_buff_templates.lua / liquid_area_buff_templates.lua)
    beast_of_nurgle_in_slime = {
        title = 'Nurgle Slime',
        subtitle = ENEMY,
        description = lines(
            'Standing in Beast of Nurgle slime.',
            'Corruption damage every ' .. v('0.35s') .. ' that ignores Toughness; scales with difficulty.',
            'Sliding or dodging: every ' .. v('0.25s') .. ' and ' .. v('+25%') .. ' damage.',
            'Movement speed ' .. v('-20%') .. ', dodge speed ' .. v('-10%') .. ', slides do not slow down.'),
    },
    -- nurgle_slime_world / havoc_enemy_corruption_liquid
    cm_habs_tree_in_slime = {
        title = 'Nurgle Slime',
        subtitle = HAZARD,
        description = lines(
            'Standing in Nurgle slime.',
            'Corruption damage every ' .. v('0.35s') .. ' that ignores Toughness; scales with difficulty.',
            'Sliding or dodging: every ' .. v('0.25s') .. ' and ' .. v('+25%') .. ' damage.',
            'Movement speed ' .. v('-20%') .. ', dodge speed ' .. v('-10%') .. ', slides do not slow down.'),
    },
    chaos_beast_of_nurgle_hit_by_vomit = {
        title = 'Vomited On',
        subtitle = ENEMY,
        description = lines(
            'Hit by Beast of Nurgle vomit.',
            'Per stack: movement speed ' .. v('-15%') .. ', dodge speed ' .. v('-10%') .. '.',
            'Up to ' .. v('3') .. ' stacks; ' .. v('10s') .. ', refreshed by each hit.'),
    },
    chaos_beast_of_nurgle_being_eaten = {
        title = 'Being Eaten',
        subtitle = ENEMY,
        description = lines(
            'Swallowed by the Beast of Nurgle.',
            'Damage every ' .. v('1s') .. ' based on your max health, ramping up to ' .. v('x3') .. ' over ' .. v('30s') .. '.'),
    },

    -- Shock
    damage_volume_electrical = {
        title = 'Electrified',
        subtitle = HAZARD,
        description = lines(
            'Standing in an electrified area.',
            'Electrocution damage every ' .. v('0.5s') .. '; scales with difficulty.',
            'Movement speed ' .. v('-15%') .. ', dodge speed ' .. v('-10%') .. '.'),
    },
    -- chaos_ogryn_houndmaster_actions.lua (melee and moving attacks)
    houndmaster_electrocution = {
        title = 'Electrocuted',
        subtitle = ENEMY,
        description = lines(
            'Shocked by an Ogryn Houndmaster attack.',
            'Per stack: Stamina cost ' .. v('x2') .. ', Stamina regeneration ' .. v('-75%') .. ',',
            'sprint speed ' .. v('-5%') .. ', dodges take ' .. v('+150%') .. ' longer to reset.',
            'Up to ' .. v('2') .. ' stacks; ' .. v('10s') .. ', refreshed by each hit.'),
    },
    -- renegade_plasma_gunner_actions.lua shoot
    renegade_plasma_gunner_toughness_reduction = {
        title = 'Plasma Burn',
        subtitle = ENEMY,
        description = lines(
            'Hit by a Scab Plasma Gunner.',
            'Toughness regeneration and replenish reduced (' .. v('x0.5') .. ' base; may scale with difficulty).',
            'Lasts ' .. v('5s') .. ', refreshed by each hit.'),
    },

    -- Spillway psyker boss (renegade_wizard_force_ball_warp projectile, wizard stage hazards)
    spillway_wizard_warp_lightning = {
        title = 'Warp Lightning',
        subtitle = ENEMY,
        description = lines(
            'Hit by the psyker boss\'s warp attack.',
            'Movement speed ' .. v('-25%') .. ' for ' .. v('5s') .. '; damage every ' .. v('0.35s') .. ' while it lasts.',
            'Also adds a stack of Warp Drain.'),
    },
    spillway_wizard_toughness_reduction_stacking = {
        title = 'Warp Drain',
        subtitle = ENEMY,
        description = lines(
            'Per stack: Toughness regeneration and replenish ' .. v('-10%') .. '.',
            'At ' .. v('3') .. ' stacks Toughness cannot be replenished at all.',
            'Lasts ' .. v('10s') .. ', refreshed by each new stack.'),
    },

    -- Expeditions
    expedition_nurgle_flies = {
        title = 'Nurgle Flies',
        subtitle = ENEMY,
        description = lines(
            'Swarmed by Nurgle flies.',
            'Movement speed ' .. v('-50%') .. '; damage every ' .. v('0.35s') .. ' while it lasts.',
            'Lasts ' .. v('15s') .. '; each melee swing cuts the remaining time by ' .. v('10%') .. '.'),
    },
    expedition_sand_vortex_move_speed = {
        title = 'Sand Vortex',
        subtitle = HAZARD,
        description = 'Near a sand vortex: movement speed ' .. v('-30%') .. '.',
    },

    -- Player states (player_buff_templates.lua)
    knocked_down_damage_tick = {
        title = 'Knocked Down',
        subtitle = STATUS,
        description = lines(
            'Losing health every ' .. v('2s') .. ' while down; paused while being revived.',
            'Hits harder the farther the nearest ally is (' .. v('50m') .. ' to ' .. v('150m') .. ').'),
    },
    knocked_down_damage_reduction_linger = {
        title = 'Just Revived',
        subtitle = STATUS,
        description = 'Damage and Toughness damage taken ' .. v('-50%') .. ' for ' .. v('3s') .. ' after getting up.',
    },
    player_spawn_grace = {
        title = 'Spawn Protection',
        subtitle = STATUS,
        description = 'No damage taken and unperceivable for ' .. v('5s') .. ' after (re)spawning.',
    },
}
