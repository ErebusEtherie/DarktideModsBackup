local mod = get_mod("for_the_emperor_sometimes")

local function chance(id, default)
    return {
        setting_id = id,
        type = "numeric",
        default_value = default,
        range = { 0, 100 },
        step_size_value = 1,
        decimals_number = 0,
    }
end

return {
    name = mod:localize("mod_name"),
    description = mod:localize("mod_description"),
    is_togglable = false,
    options = {
        widgets = {
            chance("mission_join_chance", 100),
            chance("reply_emperor_chance", 100),
            chance("reply_thanks_chance", 100),
            chance("last_standing_chance", 100),
            chance("boss_encounter_chance", 90),
            chance("horde_chance", 90),
            chance("rescued_chance", 90),
            chance("boss_chance", 90),
            chance("assist_chance", 70),
            chance("teammate_down_chance", 70),
            chance("elevator_chance", 50),
            chance("deployable_chance", 50),
            chance("grenade_chance", 30),
            chance("stimm_chance", 30),
            chance("ability_chance", 10),
            chance("killstreak_chance", 10),
            {
                setting_id = "cooldown",
                type = "numeric",
                default_value = 60,
                range = { 0, 180 },
                step_size_value = 1,
                decimals_number = 0,
            },
            chance("emperor_preference_chance", 80),
            {
                setting_id = "keybind_emperor",
                type = "keybind",
                keybind_trigger = "pressed",
                keybind_type = "function_call",
                function_name = "keybind_emperor",
                default_value = {},
            },
        },
    },
}
