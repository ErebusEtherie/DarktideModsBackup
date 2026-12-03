-- PsykerSmartQuell v1.0.14 灵能者智能散热
-- 原作者 Kevinna（Warp God，与 CrazyMonkey 合作）；整合与优化 josef0464
-- 反馈：Discord https://discord.gg/XQHduCapd  QQ 群 611624374
local mod = get_mod("PsykerSmartQuell")
return {
    name = mod:localize("mod_name"),
    description = mod:localize("mod_description"),
    is_togglable = true,
    options = {
        widgets = {
            {
                setting_id = "grp_explosion",
                type = "group",
                sub_widgets = {
                    { setting_id = "prevent_explosion_enable", type = "checkbox", default_value = true },
                    {
                        setting_id = "emergency",
                        type = "numeric",
                        range = { 0.9, 0.99 },
                        default_value = 0.97,
                        decimals_number = 2,
                        step_size_value = 0.01,
                    },
                },
            },
            {
                setting_id = "grp_staff",
                type = "group",
                sub_widgets = {
                    { setting_id = "smart_staff", type = "checkbox", default_value = true },
                    {
                        setting_id = "floor",
                        type = "numeric",
                        range = { 0.5, 0.9 },
                        default_value = 0.84,
                        decimals_number = 2,
                        step_size_value = 0.01,
                    },
                    {
                        setting_id = "ceiling",
                        type = "numeric",
                        range = { 0.8, 0.97 },
                        default_value = 0.96,
                        decimals_number = 2,
                        step_size_value = 0.01,
                    },
                },
            },
            {
                setting_id = "grp_auto",
                type = "group",
                sub_widgets = {
                    { setting_id = "auto_quell", type = "checkbox", default_value = true },
                    {
                        setting_id = "auto_quell_threshold",
                        type = "numeric",
                        range = { 0.9, 0.99 },
                        default_value = 0.96,
                        decimals_number = 2,
                        step_size_value = 0.01,
                    },
                    {
                        setting_id = "vent_hold",
                        type = "numeric",
                        range = { 0, 2.5 },
                        default_value = 0.5,
                        decimals_number = 1,
                        step_size_value = 0.1,
                    },
                    { setting_id = "vent_ignore_floor", type = "checkbox", default_value = false },
                },
            },
            {
                setting_id = "grp_cond",
                type = "group",
                sub_widgets = {
                    { setting_id = "run_no_vent", type = "checkbox", default_value = true },
                    { setting_id = "hit_no_vent", type = "checkbox", default_value = true },
                    { setting_id = "fortress_no_vent", type = "checkbox", default_value = true },
                    {
                        setting_id = "unbound_end_vent",
                        type = "numeric",
                        range = { 0, 3 },
                        default_value = 1,
                        decimals_number = 1,
                        step_size_value = 0.1,
                    },
                },
            },
            {
                setting_id = "grp_ability",
                type = "group",
                sub_widgets = {
                    { setting_id = "auto_gaze_enable", type = "checkbox", default_value = false },
                    { setting_id = "auto_vent_enable", type = "checkbox", default_value = false },
                },
            },
            {
                setting_id = "grp_debug",
                type = "group",
                sub_widgets = {
                    { setting_id = "debug_log", type = "checkbox", default_value = false },
                },
            },
        },
    },
}
