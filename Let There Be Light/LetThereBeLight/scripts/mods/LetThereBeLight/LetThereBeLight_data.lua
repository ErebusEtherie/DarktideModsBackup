local mod = get_mod("LetThereBeLight")

-- A widget with values is a dropdown whose option texts are "<setting_id>_<value>".
local function widget(setting_id, default_value, values)
    local options = values and {}

    for i, value in ipairs(values or {}) do
        options[i] = { text = setting_id .. "_" .. value, value = value }
    end

    return {
        setting_id = setting_id,
        type = values and "dropdown" or "checkbox",
        default_value = default_value,
        tooltip = setting_id .. "_tooltip",
        options = options,
    }
end

return {
    name = mod:localize("mod_name"),
    description = mod:localize("mod_description"),
    is_togglable = true,
    allow_rehooking = true,
    options = {
        widgets = {
            widget("chat_notification", true),
            widget("power_interruption_mode", "lights_on", { "off", "lights_on", "normal_environment" }),
            widget("normalize_dawn", false),
            widget("normalize_inferno", true),
            widget("remove_ventilation_purge_fog", true),
            widget("normalize_toxic_gas", true),
        },
    },
}
