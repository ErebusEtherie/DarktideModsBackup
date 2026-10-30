-- File: RingHud/scripts/mods/RingHud/context/team_stats_context.lua
-- Team-wide health and ammo averages (every player, including the local one), polled every 10 s.
-- Consumers read mod.team_average_health_fraction and mod.team_average_ammo_fraction.
local mod = get_mod("RingHud")
if not mod then return {} end

local PlayerUnitStatus           = require("scripts/utilities/attack/player_unit_status")
local Ammo                       = require("scripts/utilities/ammo")
local U                          = mod:io_dofile("RingHud/scripts/mods/RingHud/systems/utils")

local TeamStats                  = {}

local POLL_INTERVAL              = 10
local AMMO_SLOTS                 = { "slot_primary", "slot_secondary" }
local NUM_AMMO_SLOTS             = #AMMO_SLOTS

local _next_poll_t               = 0

mod.team_average_health_fraction = mod.team_average_health_fraction or 1.0
mod.team_average_ammo_fraction   = mod.team_average_ammo_fraction or 1.0

-- t is RingHud's accumulated clock (mod._ringhud_accumulated_time).
function TeamStats.update(t)
    t = t or 0

    if t < _next_poll_t then
        return
    end

    _next_poll_t                                             = t + POLL_INTERVAL

    local total_health, health_count, total_ammo, ammo_count = 0, 0, 0, 0
    local pm                                                 = Managers.player
    local players                                            = pm and pm.players and pm:players()

    if players then
        for _, player in pairs(players) do
            local unit = not player.__deleted and player.player_unit

            if unit and Unit.alive(unit) then
                local unit_data  = ScriptUnit.has_extension(unit, "unit_data_system")
                local health_ext = ScriptUnit.has_extension(unit, "health_system")
                local is_dead    = false

                -- Dead players count towards the average with zero health.
                if unit_data and health_ext then
                    is_dead      = PlayerUnitStatus.is_dead(unit_data:read_component("character_state"), health_ext)
                    health_count = health_count + 1

                    if not is_dead then
                        total_health = total_health
                            + health_ext:current_health_percent()
                            + health_ext:permanent_damage_taken_percent()
                    end
                end

                -- First slot with finite ammo (reserve + magazine) represents the player.
                if unit_data and not is_dead then
                    for i = 1, NUM_AMMO_SLOTS do
                        local slot_comp = unit_data:read_component(AMMO_SLOTS[i])

                        if slot_comp then
                            local cur_res  = U.sum_ammo_field(slot_comp.current_ammunition_reserve)
                            local max_res  = U.sum_ammo_field(slot_comp.max_ammunition_reserve)
                            local cur_clip = 0
                            local max_clip = 0

                            if slot_comp.current_ammunition_clip and slot_comp.max_ammunition_clip then
                                cur_clip = Ammo.current_ammo_in_clips(slot_comp) or 0
                                max_clip = Ammo.max_ammo_in_clips(slot_comp) or 0
                            end

                            -- During free-ammo transfer the magazine is already banked in the reserve.
                            local total_cur = slot_comp.free_ammunition_transfer == true
                                and cur_res
                                or cur_res + cur_clip
                            local total_max = max_res + max_clip

                            if total_max > 0 then
                                total_ammo = total_ammo + total_cur / total_max
                                ammo_count = ammo_count + 1
                                break
                            end
                        end
                    end
                end
            end
        end
    end

    mod.team_average_health_fraction = health_count > 0 and total_health / health_count or 1.0
    mod.team_average_ammo_fraction   = ammo_count > 0 and total_ammo / ammo_count or 1.0
end

function TeamStats.on_game_state_changed(status, state_name)
    if status == "enter" and state_name == "StateLoading" then
        _next_poll_t = 0
    end
end

return TeamStats
