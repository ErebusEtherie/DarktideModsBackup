-- File: RingHud/scripts/mods/RingHud/features/lucky_bullet_state.lua
-- Lucky Bullet: predict the next PRD roll without modifying the game's random state.
-- A single action hook also identifies results that the game has already rolled.
local mod = get_mod("RingHud")
if not mod then return end

local CriticalStrike = require("scripts/utilities/attack/critical_strike")
local SpecialRules = require("scripts/settings/ability/special_rules_settings").special_rules
local OgrynSettings = require("scripts/settings/talent/talent_settings").ogryn_1
local BASE_CHANCE = OgrynSettings.passive_1.free_ammo_proc_chance

function mod.lucky_bullet_reset()
    mod.lucky_bullet_force_visible = false
    mod._lucky_bullet_checked_action = nil
    mod._lucky_bullet_checked_start_t = nil
    mod._lucky_bullet_checked_result = nil
end

mod.lucky_bullet_reset()

-- DMF hook_require can replay this callback for multiple stored requires of the
-- same ActionWeaponBase class. Never register the same method hook twice.
local lucky_strike_hook_installed = false
mod:hook_require("scripts/extension_systems/weapon/actions/action_weapon_base", function(ActionWeaponBase)
    if lucky_strike_hook_installed or not ActionWeaponBase then
        return
    end
    lucky_strike_hook_installed = true
    mod:hook(ActionWeaponBase, "_check_for_lucky_strike", function(func, self, ...)
        local result = func(self, ...)

        if self._is_local_unit and self._wielded_slot == "slot_secondary" then
            mod._lucky_bullet_checked_action = self
            mod._lucky_bullet_checked_start_t = self._weapon_action_component and self._weapon_action_component.start_t
            mod._lucky_bullet_checked_result = result == true
        end

        return result
    end)
end)

-- Only invoked for a single-round secondary weapon when the talent bar or any
-- ammo-clip display is enabled, even if the magazine is empty or stowed.
-- The confirmed action result depends on the shooting state.
-- State output is pre-cleared by RingHud_state_player.lua on each update.
function mod.lucky_bullet_update_state(unit_data, buff_ext, player_unit, ammo_data)
    if not (unit_data and buff_ext and player_unit and ammo_data) then return end

    local talent_ext = ScriptUnit.has_extension(player_unit, "talent_system")
    if not talent_ext then return end

    -- This indicator is for the base 15-percent Leadbelcher talent only.
    -- The separate improved special rule is deliberately not sufficient.
    if not talent_ext:has_special_rule(SpecialRules.ogryn_leadbelcher) then
        return
    end

    local chance = BASE_CHANCE

    local stats = buff_ext:stat_buffs()
    chance = chance + ((stats and stats.leadbelcher_chance_bonus) or 0)
    if buff_ext:has_keyword("guaranteed_leadbelcher") then
        chance = 1
    end

    ammo_data.lucky_bullet_chance = math.clamp(chance, 0, 1)
    ammo_data.lucky_bullet_guaranteed = chance >= 1

    local state = ammo_data.lucky_bullet_guaranteed and 3 or 0

    -- Only a still-pending shooting action can override the next-roll preview.
    if ammo_data.wielded_slot_name == "slot_secondary" and ammo_data.uses_ammo then
        local checked_action = mod._lucky_bullet_checked_action
        if checked_action and checked_action._player_unit == player_unit
            and checked_action._weapon_template
            and checked_action._weapon_template.name == ammo_data.weapon_template_name then
            local weapon_action = unit_data:read_component("weapon_action")
            local shooting = checked_action._action_component
            local fire_state = shooting and shooting.fire_state
            local roll_pending = fire_state == "waiting_to_shoot"
                or fire_state == "prepare_shooting"
                or fire_state == "prepare_simultaneous_shot"
                or fire_state == "start_shooting"
                or fire_state == "shooting"

            if roll_pending and weapon_action
                and mod._lucky_bullet_checked_start_t ~= nil
                and weapon_action.start_t == mod._lucky_bullet_checked_start_t then
                ammo_data.lucky_bullet_roll_pending = true
                ammo_data.lucky_bullet_confirmed = mod._lucky_bullet_checked_result == true
                -- Failed confirmed roll must not be replaced by a later prediction.
                ammo_data.lucky_bullet_colour_state = ammo_data.lucky_bullet_confirmed
                    and (ammo_data.lucky_bullet_guaranteed and 3 or 2) or 0
                return
            end
        end
    end

    -- Vanilla returns immediately for a guaranteed roll without touching PRD.
    if ammo_data.lucky_bullet_guaranteed then
        ammo_data.lucky_bullet_next = true
        ammo_data.lucky_bullet_colour_state = 3
        return
    end

    local crit = unit_data:read_component("critical_strike")
    if crit and crit.seed ~= nil then
        -- Discard new_prd_state/new_seed: this is only a read-only preview.
        ammo_data.lucky_bullet_next = CriticalStrike.is_critical_strike(chance, crit.prd_state, crit.seed) == true
        if not ammo_data.lucky_bullet_guaranteed and ammo_data.lucky_bullet_next then
            state = 1
        end
    end

    ammo_data.lucky_bullet_colour_state = state
end
