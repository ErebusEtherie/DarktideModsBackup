local mod = get_mod("MeSecurumFacio")
local ROOT = "MeSecurumFacio/scripts/mods/MeSecurumFacio/"
local VERSION = "1.0.1.1"
local translations = mod:io_dofile(ROOT .. "MeSecurumFacio_localization") or {}
local language = mod:get("interface_language") or "en"

local GREEN = "182,255,0" -- #B6FF00
local PURPLE = "125,83,255" -- #7D53FF
local TAB_STYLE = {
    font_color = { 255, 182, 255, 0 },
    font_color_hover = { 255, 125, 83, 255 },
    font_color_selected = { 255, 125, 83, 255 },
    font_size = 22,
}

local function L(text_id)
    local entry = translations[text_id]
    return entry and (entry[language] or entry.en) or text_id
end

local function color(rgb, text)
    return string.format("{#color(%s)}%s{#reset()}", rgb, text)
end

local function title(text_id)
    return color(GREEN, L(text_id))
end

local function group_title(text_id)
    return color(PURPLE, L(text_id))
end

local function description(text_id)
    return color(PURPLE, L(text_id))
end

local function checkbox(setting_id, default_value)
    return {
        setting_id = setting_id,
        type = "checkbox",
        default_value = default_value,
        title = title(setting_id),
        tooltip = description(setting_id .. "_description"),
    }
end

local function group(setting_id, tab_id, sub_widgets)
    local widget = {
        setting_id = setting_id,
        type = "group",
        title = group_title(setting_id),
        tooltip = description(setting_id .. "_description"),
        sub_widgets = sub_widgets,
    }

    if tab_id then
        widget.tab = group_title(tab_id)
        widget.tab_overrides = TAB_STYLE
    end

    return widget
end

local function master_checkbox(setting_id, tab_id, sub_widgets)
    local widget = checkbox(setting_id, true)
    if tab_id then
        widget.tab = group_title(tab_id)
        widget.tab_overrides = TAB_STYLE
    end
    widget.sub_widgets = sub_widgets
    return widget
end

local language_options = {
    { text = "English", value = "en" },
    { text = "Português (Brasil)", value = "br-pt" },
    { text = "Español", value = "es" },
    { text = "Français", value = "fr" },
    { text = "简体中文", value = "zh-cn" },
    { text = "繁體中文", value = "zh-tw" },
    { text = "日本語", value = "ja" },
    { text = "한국어", value = "ko" },
    { text = "Русский", value = "ru" },
    { text = "Deutsch", value = "de" },
}

return {
    name = color(GREEN, "ME SECURUM") .. " " .. color(PURPLE, "FACIO") .. " " .. color(GREEN, "v" .. VERSION),
    description = description("mod_description"),
    is_togglable = true,
    options = {
        localize = false,
        collapsed_widgets = {
            "ability_intent_enabled",
            "weapon_action_intent_enabled",
            "equipment_queue_enabled",
            "movement_flow_enabled",
            "edge_guard_enabled",
            "advanced_sprint_settings",
            "advanced_ledge_settings",
            "debug_settings",
        },
        widgets = {
            group("general_group", "tab_general", {
                {
                    setting_id = "interface_language",
                    type = "dropdown",
                    default_value = "en",
                    options = language_options,
                    title = title("interface_language"),
                    tooltip = description("interface_language_description"),
                    require_restart = true,
                },
                {
                    setting_id = "print_status_button",
                    type = "button",
                    title = title("print_status_button"),
                    tooltip = description("print_status_button_description"),
                    button_text = L("print_status_button_text"),
                    function_name = "print_status",
                    button_trigger = "pressed",
                },
            }),

            group("actions_group", "tab_actions", {
                master_checkbox("ability_intent_enabled", nil, {
                    checkbox("protect_active_ability_key", false),
                    checkbox("protect_active_ability_sprint", false),
                    checkbox("suppress_ability_hold", false),
                }),

                master_checkbox("weapon_action_intent_enabled", nil, {
                    checkbox("special_block_priority", true),
                    checkbox("special_aim_priority", true),
                }),

                master_checkbox("equipment_queue_enabled", nil, {
                    {
                        setting_id = "queue_limit",
                        type = "numeric",
                        default_value = 3,
                        range = { 1, 5 },
                        title = title("queue_limit"),
                        tooltip = description("queue_limit_description"),
                    },
                    checkbox("queue_blitz_switch", true),
                }),
            }),

            group("movement_group", "tab_movement", {
                master_checkbox("movement_flow_enabled", nil, {
                    group("sprint_settings", nil, {
                        {
                            setting_id = "simplified_sprint_mode",
                            type = "dropdown",
                            default_value = "persistent",
                            title = title("simplified_sprint_mode"),
                            tooltip = description("simplified_sprint_mode_description"),
                            options = {
                                { text = L("sprint_mode_persistent"), value = "persistent" },
                                { text = L("sprint_mode_always"), value = "always" },
                                { text = L("sprint_mode_toggle"), value = "toggle" },
                                { text = L("sprint_mode_hold"), value = "hold" },
                                { text = L("sprint_mode_hold_walk"), value = "hold_walk" },
                                { text = L("sprint_mode_off"), value = "off" },
                                { text = L("sprint_mode_custom"), value = "custom" },
                            },
                        },
                    }),
                    group("advanced_sprint_settings", nil, {
                        {
                            setting_id = "continuous_sprint_flow",
                            type = "checkbox",
                            default_value = true,
                            title = title("continuous_sprint_flow"),
                            tooltip = description("continuous_sprint_flow_description"),
                            sub_widgets = {
                                checkbox("sprint_forward_auto", false),
                                checkbox("sprint_key_toggle", false),
                                checkbox("sprint_key_hold", false),
                                checkbox("sprint_unless_held", false),
                            },
                        },
                        checkbox("sprint_slide_assist", false),
                        checkbox("sprint_recovery_pause", true),
                    }),
                    group("dodge_settings", nil, {
                        checkbox("directional_jump_guard", true),
                        checkbox("allow_sprint_dodge", false),
                        checkbox("dodge_slide_assist", true),
                        checkbox("dodge_hold_slide", false),
                        checkbox("repeat_dodge_while_held", false),
                    }),
                    group("crouch_settings", nil, {
                        checkbox("smart_crouch_toggle", false),
                    }),
                    group("misc_settings", nil, {
                        checkbox("airborne_vault_assist", false),
                    }),
                }),
            }),

            group("safety_group", "tab_safety", {
                master_checkbox("edge_guard_enabled", nil, {
                    checkbox("edge_guard_jump", true),
                    checkbox("edge_guard_dodge", true),
                    checkbox("edge_guard_dash", false),
                    checkbox("edge_warning_message", true),
                    group("advanced_ledge_settings", nil, {
                        {
                            setting_id = "edge_probe_distance",
                            type = "numeric",
                            default_value = 1.4,
                            range = { 0.5, 3.0 },
                            decimals_number = 1,
                            step_size_value = 0.1,
                            unit_text = "m",
                            title = title("edge_probe_distance"),
                            tooltip = description("edge_probe_distance_description"),
                        },
                        {
                            setting_id = "dash_edge_probe_distance",
                            type = "numeric",
                            default_value = 3.5,
                            range = { 1.0, 8.0 },
                            decimals_number = 1,
                            step_size_value = 0.1,
                            unit_text = "m",
                            title = title("dash_edge_probe_distance"),
                            tooltip = description("dash_edge_probe_distance_description"),
                        },
                        {
                            setting_id = "unsafe_drop_depth",
                            type = "numeric",
                            default_value = 2.5,
                            range = { 1.0, 8.0 },
                            decimals_number = 1,
                            step_size_value = 0.1,
                            unit_text = "m",
                            title = title("unsafe_drop_depth"),
                            tooltip = description("unsafe_drop_depth_description"),
                        },
                    }),
                }),
            }),

            group("diagnostics_group", "tab_diagnostics", {
                group("debug_settings", nil, {
                    checkbox("edge_trace_enabled", false),
                    checkbox("ability_trace_enabled", false),
                    checkbox("weapon_action_trace_enabled", false),
                    checkbox("equipment_trace_enabled", false),
                    checkbox("movement_trace_enabled", false),
                }),
                group("thanks_footer", nil, {
                    {
                        setting_id = "thanks_message",
                        type = "button",
                        title = group_title("thanks_message"),
                        tooltip = description("thanks_message_description"),
                        button_text = L("thanks_button_text"),
                        function_name = "show_thanks",
                        button_trigger = "pressed",
                    },
                }),
            }),
        },
    },
}
