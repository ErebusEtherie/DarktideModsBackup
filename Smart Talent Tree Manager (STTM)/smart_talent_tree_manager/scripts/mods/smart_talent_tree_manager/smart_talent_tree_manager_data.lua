local mod = get_mod("smart_talent_tree_manager")

return {
    name = mod:localize("mod_name"),
    description = mod:localize("mod_description"),
    is_togglable = true,
    allow_rehooking = true,
    options = {
        widgets = {
            {
                setting_id    = "debug_enabled",
                type          = "checkbox",
                default_value = false,
                tooltip       = "sttm_debug_logger_tooltip",
            },
            {
                setting_id    = "font_type",
                type          = "dropdown",
                default_value = "machine_medium",
                options       = {
                    { text = "font_machine_medium", value = "machine_medium" },
                    { text = "font_friz_quadrata", value = "friz_quadrata" },
                    { text = "font_friz_quadrata_regular", value = "friz_quadrata_regular" },
                    { text = "font_rexlia", value = "rexlia" },
                    { text = "font_arial", value = "arial" },
                    { text = "font_proxima_nova_bold", value = "proxima_nova_bold" },
                    { text = "font_proxima_nova_medium", value = "proxima_nova_medium" },
                    { text = "font_proxima_nova_light", value = "proxima_nova_light" },
                    { text = "font_proxima_nova_regular", value = "proxima_nova_regular" },
                    { text = "font_itc_novarese_medium", value = "itc_novarese_medium" },
                    { text = "font_itc_novarese_bold", value = "itc_novarese_bold" },
                },
                tooltip       = "sttm_font_type_tooltip",
            },
            {
                setting_id    = "font_size",
                type          = "numeric",
                default_value = 0,
                range         = { 0, 24 },
                decimals_number = 0,
                tooltip       = "sttm_font_size_tooltip",
            },
            {
                setting_id    = "ui_opacity",
                type          = "numeric",
                default_value = 1.0,
                range         = { 0.4, 1.0 },
                decimals_number = 2,
                tooltip       = "sttm_ui_opacity_tooltip",
            },
            {
                setting_id    = "panel_opacity",
                type          = "numeric",
                default_value = 1.0,
                range         = { 0.0, 1.0 },
                decimals_number = 2,
                tooltip       = "sttm_panel_opacity_tooltip",
            },
            {
                setting_id    = "compact_mode",
                type          = "checkbox",
                default_value = false,
                tooltip       = "sttm_compact_mode_tooltip",
            },
        },
    },
}