local mod = get_mod("NoCorpses")

local color_option = {}

local _is_duplicated = function(a, color_name)
    local join = function(t)
        return string.format("%s,%s,%s", t[2], t[3], t[4])
    end

    for i, entry in ipairs(color_option) do
        local b = Color[entry.text](255, true)

        if join(a) == join(b) then
            if color_name < entry.text then

                entry.text = color_name
                entry.value = color_name
            end
            return true
        end
    end

    return false
end

for i, name in ipairs(Color.list) do
    if not _is_duplicated(Color[name](255, true), name) then
        color_option[#color_option + 1] = { text = name, value = name }
    end
end

table.sort(color_option, function(a, b)
    return a.text < b.text
end)

local default_outline_color = color_option[1] and color_option[1].value or "black"
for _, entry in ipairs(color_option) do
    if entry.value == "black" then
        default_outline_color = "black"
        break
    end
end

return {
    name = mod:localize("mod_title"),
    description = mod:localize("mod_description"),
    is_togglable = true,
    options = {
        widgets = {
            {
                setting_id = "enabled",
                type = "checkbox",
                default_value = true,
            },

            {
                setting_id = "group_regular",
                type = "group",
                sub_widgets = {
                    {
                        setting_id = "remove_regular",
                        type = "checkbox",
                        default_value = true,
                        sub_widgets = {
                            {
                                setting_id = "regular_delay",
                                type = "numeric",
                                default_value = 0,
                                range = { 0, 10 },
                            },
                        },
                    },
                },
            },
            {
                setting_id = "group_elite",
                type = "group",
                sub_widgets = {
                    {
                        setting_id = "remove_elite",
                        type = "checkbox",
                        default_value = true,
                        sub_widgets = {
                            {
                                setting_id = "elite_delay",
                                type = "numeric",
                                default_value = 0,
                                range = { 0, 10 },
                            },
                        },
                    },
                },
            },
            {
                setting_id = "group_specialist",
                type = "group",
                sub_widgets = {
                    {
                        setting_id = "remove_specialist",
                        type = "checkbox",
                        default_value = true,
                        sub_widgets = {
                            {
                                setting_id = "specialist_delay",
                                type = "numeric",
                                default_value = 0,
                                range = { 0, 10 },
                            },
                        },
                    },
                },
            },
            {
                setting_id = "group_boss",
                type = "group",
                sub_widgets = {
                    {
                        setting_id = "remove_boss",
                        type = "checkbox",
                        default_value = true,
                        sub_widgets = {
                            {
                                setting_id = "boss_delay",
                                type = "numeric",
                                default_value = 0,
                                range = { 0, 10 },
                            },
                        },
                    },
                },
            },

            {
                setting_id = "group_x_marker",
                type = "group",
                sub_widgets = {
                    {
                        setting_id = "x_marker_group_basic",
                        type = "group",
                        sub_widgets = {
                            {
                                setting_id = "x_marker_color_by_category",
                                type = "checkbox",
                                default_value = true,
                            },
                            {
                                setting_id = "x_marker_only_self_kills",
                                type = "checkbox",
                                default_value = true,
                            },
                            {
                                setting_id = "x_marker_integer_switch",
                                type = "checkbox",
                                default_value = false,
                            },
                        },
                    },
                    {
                        setting_id = "x_marker_group_colors",
                        type = "group",
                        sub_widgets = {
                            {
                                setting_id = "x_marker_elite_color",
                                type = "dropdown",
                                default_value = color_option[1] and color_option[1].value or "white_smoke",
                                options = table.clone(color_option),
                            },
                            {
                                setting_id = "x_marker_specialist_color",
                                type = "dropdown",
                                default_value = color_option[1] and color_option[1].value or "white_smoke",
                                options = table.clone(color_option),
                            },
                        },
                    },
                    {
                        setting_id = "x_marker_group_appearance",
                        type = "group",
                        sub_widgets = {
                            {
                                setting_id = "x_marker_icon_shape",
                                type = "dropdown",
                                default_value = "x",
                                options = {
                                    { text = "nocorpses_marker_icon_x", value = "x" },
                                    { text = "nocorpses_marker_icon_o", value = "o" },
                                },
                            },
                            {
                                setting_id = "x_marker_duration",
                                type = "numeric",
                                default_value = 1.5,
                                range = { 0, 10 },
                                decimals_number = 2,
                            },
                            {
                                setting_id = "x_marker_scale",
                                type = "numeric",
                                default_value = 1,
                                range = { 0, 10 },
                                decimals_number = 2,
                            },
                            {
                                setting_id = "x_marker_outline_thickness",
                                type = "numeric",
                                default_value = 2,
                                range = { 0, 10 },
                                decimals_number = 2,
                            },
                            {
                                setting_id = "x_marker_outline_color",
                                type = "dropdown",
                                default_value = default_outline_color,
                                options = table.clone(color_option),
                            },
                            {
                                setting_id = "x_marker_alpha",
                                type = "numeric",
                                default_value = 9,
                                range = { 0, 10 },
                                decimals_number = 2,
                            },
                            {
                                setting_id = "x_marker_height",
                                type = "numeric",
                                default_value = 0.5,
                                range = { 0, 10 },
                                decimals_number = 2,
                            },
                        },
                    },
                },
            },
        },
    },
}
