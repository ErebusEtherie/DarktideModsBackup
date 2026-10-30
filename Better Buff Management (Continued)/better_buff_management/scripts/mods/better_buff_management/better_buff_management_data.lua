local mod = get_mod('better_buff_management')

-- The 'button' widget type only exists in DMF 26.08.19+. Older DMF rejects it, fails the whole
-- options init and new_mod returns nil, so the mod doesn't load at all. Feature-detect the same
-- release via dmf.mod_settings_reset_event (added together with button widgets) and drop the
-- button on older DMF -- the keybind still opens the editor.
local dmf = get_mod('DMF')
local supports_button_widget = dmf ~= nil and dmf.mod_settings_reset_event ~= nil

local data = {
    name = mod:localize('mod_name'),
    description = mod:localize('mod_description'),
    is_togglable = true,
    options = {
        widgets = {
            {
                setting_id = 'open_editor',
                type = 'button',
                button_text = 'open_editor_button',
                button_trigger = 'pressed',
                function_name = 'configure_buffs'
            },
            {
                setting_id = 'configure_buffs',
                type = 'keybind',
                default_value = {},
                keybind_global = false,
                keybind_trigger = 'pressed',
                keybind_type = 'function_call',
                function_name = 'configure_buffs'
            },
            -- {
            --     setting_id = 'add_buff_direction',
            --     type = 'dropdown',
            --     default_value = 'end',
            --     options = {
            --         { text = 'add_buff_direction_option_end', value = 'end' },
            --         { text = 'add_buff_direction_option_middle', value = 'middle' },
            --         { text = 'add_buff_direction_option_start', value = 'start' }
            --     }
            -- },
            -- {
            --     setting_id = 'toggle_hidden_buffs',
            --     type = 'checkbox',
            --     default_value = false
            -- },
            {
                setting_id = 'toggle_default_bar',
                type = 'checkbox',
                default_value = false
            },
            {
                setting_id = 'leave_default_bar_alone',
                type = 'checkbox',
                default_value = false
            },
            {
                setting_id = 'group_buffs_in_categories',
                type = 'checkbox',
                default_value = false
            },
            {
                setting_id = 'enable_recent_buff_observer',
                type = 'checkbox',
                default_value = false
            },
            {
                setting_id = 'recent_buffs_display_limit',
                type = 'dropdown',
                default_value = 30,
                options = {
                    { text = 'recent_buffs_display_limit_option_5', value = 5 },
                    { text = 'recent_buffs_display_limit_option_10', value = 10 },
                    { text = 'recent_buffs_display_limit_option_15', value = 15 },
                    { text = 'recent_buffs_display_limit_option_20', value = 20 },
                    { text = 'recent_buffs_display_limit_option_25', value = 25 },
                    { text = 'recent_buffs_display_limit_option_30', value = 30 },
                    { text = 'recent_buffs_display_limit_option_35', value = 35 },
                    { text = 'recent_buffs_display_limit_option_40', value = 40 },
                    { text = 'recent_buffs_display_limit_option_45', value = 45 },
                    { text = 'recent_buffs_display_limit_option_50', value = 50 }
                }
            },
            {
                setting_id = 'combat_fade_general',
                type = 'group',
                sub_widgets = {
                    {
                        setting_id = 'combat_fade_enabled',
                        type = 'checkbox',
                        default_value = false
                    },
                    {
                        setting_id = 'combat_fade_timeout',
                        type = 'numeric',
                        default_value = 5,
                        range = { 1, 30 },
                        decimals_number = 1,
                        step_size_value = 0.5
                    }
                }
            },
            {
                setting_id = 'combat_fade_fading',
                type = 'group',
                sub_widgets = {
                    {
                        setting_id = 'combat_fade_in_duration',
                        type = 'numeric',
                        default_value = 0.25,
                        range = { 0, 3 },
                        decimals_number = 2,
                        step_size_value = 0.05
                    },
                    {
                        setting_id = 'combat_fade_out_duration',
                        type = 'numeric',
                        default_value = 1,
                        range = { 0, 5 },
                        decimals_number = 2,
                        step_size_value = 0.1
                    },
                    {
                        setting_id = 'combat_fade_opacity',
                        type = 'numeric',
                        default_value = 0,
                        range = { 0, 1 },
                        decimals_number = 2,
                        step_size_value = 0.05
                    }
                }
            }
        }
    }
}

if not supports_button_widget then
    table.remove(data.options.widgets, 1) -- the 'open_editor' button
end

return data
