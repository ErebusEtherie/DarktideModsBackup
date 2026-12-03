local mod = get_mod("gg")

local function color(event)
    return {
        setting_id = event .. "_color",
        type = "color",
        title = "color",
        tooltip = "color_description",
        default_value = event == "thank_you" and { 255, 79, 175, 255 } or { 255, 255, 242, 230 },
        has_alpha = false,
    }
end

return {
    name = mod:localize("mod_name"),
    description = mod:localize("mod_description"),
    is_togglable = false,
    options = {
        widgets = {
            {
                setting_id = "mission_started",
                type = "checkbox",
                default_value = true,
                sub_widgets = { color("mission_started") },
            },
            {
                setting_id = "self_joined",
                type = "checkbox",
                default_value = true,
                sub_widgets = { color("self_joined") },
            },
            {
                setting_id = "player_joined",
                type = "checkbox",
                default_value = true,
                sub_widgets = { color("player_joined") },
            },
            {
                setting_id = "mission_completed",
                type = "checkbox",
                default_value = true,
                sub_widgets = { color("mission_completed") },
            },
            {
                setting_id = "mission_failed",
                type = "checkbox",
                default_value = true,
                sub_widgets = { color("mission_failed") },
            },
            {
                setting_id = "party_self_joined",
                type = "checkbox",
                default_value = true,
                sub_widgets = { color("party_self_joined") },
            },
            {
                setting_id = "party_player_joined",
                type = "checkbox",
                default_value = true,
                sub_widgets = { color("party_player_joined") },
            },
            {
                setting_id = "boss_spawned",
                type = "checkbox",
                default_value = true,
                sub_widgets = { color("boss_spawned") },
            },
            {
                setting_id = "daemonhost_tagged",
                type = "checkbox",
                default_value = true,
                sub_widgets = { color("daemonhost_tagged") },
            },
            {
                setting_id = "ammo_crate_tagged",
                type = "checkbox",
                default_value = true,
                sub_widgets = { color("ammo_crate_tagged") },
            },
            {
                setting_id = "ammo_crate_deployed",
                type = "checkbox",
                default_value = true,
                sub_widgets = { color("ammo_crate_deployed") },
            },
            {
                setting_id = "medical_crate_tagged",
                type = "checkbox",
                default_value = true,
                sub_widgets = { color("medical_crate_tagged") },
            },
            {
                setting_id = "medical_crate_deployed",
                type = "checkbox",
                default_value = true,
                sub_widgets = { color("medical_crate_deployed") },
            },
            {
                setting_id = "health_station_tagged",
                type = "checkbox",
                default_value = true,
                sub_widgets = { color("health_station_tagged") },
            },
            {
                setting_id = "med_stimm_tagged",
                type = "checkbox",
                default_value = true,
                sub_widgets = { color("med_stimm_tagged") },
            },
            {
                setting_id = "grenade_tagged",
                type = "checkbox",
                default_value = true,
                sub_widgets = { color("grenade_tagged") },
            },
            {
                setting_id = "sorry_for_barrel",
                type = "checkbox",
                default_value = true,
                sub_widgets = { color("sorry_for_barrel") },
            },
            {
                setting_id = "sorry_for_poxburster",
                type = "checkbox",
                default_value = true,
                sub_widgets = { color("sorry_for_poxburster") },
            },
            {
                setting_id = "help",
                type = "checkbox",
                default_value = true,
                sub_widgets = { color("help") },
            },
            {
                setting_id = "thank_you",
                type = "checkbox",
                default_value = true,
                sub_widgets = {
                    color("thank_you"),
                    {
                        setting_id = "thank_you_use_system_text",
                        type = "checkbox",
                        default_value = false,
                        sub_widgets = {
                            {
                                setting_id = "thank_you_use_system_voice",
                                type = "checkbox",
                                default_value = false,
                            },
                        },
                    },
                },
            },
        },
    },
}
