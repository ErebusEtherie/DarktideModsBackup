local mod = get_mod("LoadoutAnalyzer")

return {
    name = mod:localize("mod_name"),
    description = mod:localize("mod_description"),
    is_togglable = true,
    options = {
        widgets = {
            {
                setting_id = "open_key",
                type = "keybind",
                default_value = { "f8" },
                keybind_trigger = "pressed",
                keybind_type = "function_call",
                function_name = "toggle_window",
            },
        },
    },
}
