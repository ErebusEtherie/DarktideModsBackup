-- File: RingHud/scripts/mods/RingHud/RingHud_data.lua

local mod = get_mod("RingHud")
if not mod then return end

-- Original visual radii at ring_scale 1: half quad width times the
-- untouched forcesword_bar SizeThicknessOutline[1] shader value.
mod.PLAYER_RING_RADIUS_DEFAULTS = {
    toughness = 95.4, -- 360 * 0.53 / 2
    peril = 54,
    stamina = 54,
    charge = 54,
    dodge = 54, -- 240 * 0.45 / 2
    blitz = 38.88,
    talent = 38.88,
    ammo = 38.88, -- 192 * 0.405 / 2
}
-- Keep each band within its original shader quad so large values cannot clip.
mod.PLAYER_RING_RADIUS_LIMITS = {
    toughness = { 20, 160 },
    peril = { 20, 110 },
    stamina = { 20, 110 },
    charge = { 20, 110 },
    dodge = { 20, 110 },
    blitz = { 20, 85 },
    talent = { 20, 85 },
    ammo = { 20, 85 },
}

mod:io_dofile("RingHud/scripts/mods/RingHud/systems/RingHud_colors")

local function _is_argb255_tuple(t)
    return type(t) == "table"
        and type(t[1]) == "number"
        and type(t[2]) == "number"
        and type(t[3]) == "number"
        and type(t[4]) == "number"
end

local function _palette_options()
    local opts, i = {}, 1
    for name, v in pairs(mod.PALETTE_ARGB255 or {}) do
        if _is_argb255_tuple(v) then
            opts[i] = { value = name, text = name }
            i = i + 1
        end
    end
    table.sort(opts, function(a, b) return a.text < b.text end)
    return opts
end

local function _get_font_options()
    local FontDefinitions = require("scripts/managers/ui/ui_fonts_definitions")
    local fonts = FontDefinitions.fonts or {}
    local options = {}
    local i = 1

    for font_name, _ in pairs(fonts) do
        local readable = font_name:gsub("_", " "):gsub("(%a)([%w]*)", function(first, rest)
            return first:upper() .. rest
        end)

        local text = string.format("{#font(%s)}%s{#reset()}", font_name, readable)

        options[i] = { text = text, value = font_name }
        i = i + 1
    end

    table.sort(options, function(a, b) return a.value < b.value end)

    return options
end

local DATA = {
    name = mod:localize("mod_name"),
    description = mod:localize("mod_description"),
    is_togglable = true,

    options = {
        widgets = {
            {
                setting_id  = "top_supergroup",
                type        = "group",
                sub_widgets = {
                    {
                        setting_id  = "top_group",
                        type        = "group",
                        sub_widgets = {
                            {
                                setting_id      = "show_all_hud_hotkey",
                                type            = "keybind",
                                default_value   = {},
                                tooltip         = "show_all_hud_hotkey_tooltip",
                                keybind_trigger = "held",
                                keybind_type    = "function_call",
                                function_name   = "handle_show_all_hud_hotkey_state",
                            },
                            {
                                setting_id = "minimal_objective_feed_enabled", type = "checkbox", default_value = true,
                            },
                            {
                                setting_id      = "trigger_detection_range",
                                type            = "numeric",
                                default_value   = 15,
                                range           = { 5, 25 },
                                decimals_number = 0,
                                tooltip         = "trigger_detection_tooltip",
                            },
                        },
                    },
                    ------------------------------------------------------------------
                    -- Vanilla HUD Visibility
                    ------------------------------------------------------------------
                    {
                        setting_id  = "default_hud_visibility_settings",
                        type        = "group",
                        sub_widgets = {
                            { setting_id = "hide_default_player",  type = "checkbox", default_value = false },
                            { setting_id = "hide_default_ability", type = "checkbox", default_value = false },
                            { setting_id = "hide_default_weapons", type = "checkbox", default_value = false },
                        }
                    },
                },
            },
            ------------------------------------------------------------------
            -- Layout
            ------------------------------------------------------------------
            {
                setting_id  = "layout_supergroup",
                type        = "group",
                sub_widgets = {
                    {
                        setting_id  = "position_settings",
                        type        = "group",
                        sub_widgets = {
                            {
                                setting_id      = "player_hud_offset_x",
                                localize        = false,
                                title           = mod:localize("glossary_x"),
                                text            = mod:localize("glossary_x"),
                                type            = "numeric",
                                default_value   = 0,
                                range           = { -1400, 1400 },
                                decimals_number = 0,
                                step_size_value = 5,
                            },
                            {
                                setting_id      = "player_hud_offset_y",
                                localize        = false,
                                title           = mod:localize("glossary_y"),
                                text            = mod:localize("glossary_y"),
                                type            = "numeric",
                                default_value   = 0,
                                range           = { -1000, 1000 },
                                decimals_number = 0,
                                step_size_value = 5,
                            },
                            {
                                setting_id    = "crosshair_shake_dropdown",
                                type          = "dropdown",
                                default_value = "crosshair_shake_always",
                                options       = {
                                    { text = "glossary_on",         value = "crosshair_shake_always" },
                                    { text = "crosshair_shake_ads", value = "crosshair_shake_ads" },
                                    { text = "glossary_off",        value = "crosshair_shake_disabled" },
                                },
                            },
                        }
                    },
                    {
                        setting_id  = "text_settings",
                        type        = "group",
                        sub_widgets = {
                            {
                                setting_id      = "player_hud_text_offset",
                                type            = "numeric",
                                default_value   = 0,
                                range           = { -100, 100 },
                                decimals_number = 0,
                            },
                            {
                                setting_id      = "player_hud_text_size",
                                type            = "numeric",
                                default_value   = 18,
                                range           = { 10, 40 },
                                decimals_number = 0,
                            },
                            {
                                setting_id    = "player_hud_font",
                                title         = mod:localize("player_hud_font"),
                                type          = "dropdown",
                                default_value = "proxima_nova_bold",
                                options       = _get_font_options(),
                                localize      = false,
                            },
                        },
                    },
                },
            },
            {
                setting_id  = "size_supergroup",
                type        = "group",
                sub_widgets = {
                    {
                        setting_id  = "layout_settings",
                        type        = "group",
                        sub_widgets = {
                            {
                                setting_id      = "ring_scale",
                                localize        = false,
                                title           = mod:localize("glossary_hud_scale"),
                                text            = mod:localize("glossary_hud_scale"),
                                type            = "numeric",
                                default_value   = 1.0,
                                range           = { 0.5, 2.0 },
                                decimals_number = 1,
                            },
                            {
                                setting_id    = "ring_offset_bias",
                                type          = "numeric",
                                default_value = 0,
                                range         = { 0, 200 },
                            },
                            {
                                setting_id    = "scanner_offset_bias_override",
                                type          = "numeric",
                                default_value = 0,
                                range         = { 0, 200 },
                            },
                        },
                    },
                    {
                        setting_id  = "ads_settings",
                        type        = "group",
                        sub_widgets = {
                            {
                                setting_id      = "ads_scale_override",
                                localize        = false,
                                title           = mod:localize("glossary_hud_scale"),
                                text            = mod:localize("glossary_hud_scale"),
                                type            = "numeric",
                                default_value   = 1.0,
                                range           = { 0.5, 2.0 },
                                decimals_number = 1,
                            },
                            {
                                setting_id    = "ads_visibility_dropdown",
                                type          = "dropdown",
                                default_value = "ads_vis_normal",
                                options       = {
                                    { text = "glossary_default",         value = "ads_vis_normal" },
                                    { text = "ads_vis_hide_in_ads",      value = "ads_vis_hide_in_ads" },
                                    { text = "ads_vis_hide_outside_ads", value = "ads_vis_hide_outside_ads" },
                                    { text = "ads_vis_hotkey",           value = "ads_vis_hotkey" },
                                },
                            },
                            {
                                setting_id    = "ads_offset_bias_override",
                                type          = "numeric",
                                default_value = 0,
                                range         = { 0, 200 },
                            },
                        },
                    },
                },
            },
            {
                setting_id  = "combat_supergroup",
                type        = "group",
                sub_widgets = {
                    ------------------------------------------------------------------
                    -- Survival
                    ------------------------------------------------------------------
                    {
                        setting_id  = "survival_settings",
                        type        = "group",
                        sub_widgets = {
                            {
                                setting_id    = "dodge_viz_threshold",
                                type          = "numeric",
                                default_value = 1,
                                range         = { -1, 8 },
                                tooltip       = "dodge_viz_tooltip",
                            },
                            {
                                setting_id      = "stamina_viz_threshold",
                                type            = "numeric",
                                default_value   = 0.10,
                                range           = { -0.01, 1.00 },
                                decimals_number = 2,
                                tooltip         = "stamina_viz_tooltip",
                            },
                            {
                                setting_id    = "toughness_bar_dropdown",
                                type          = "dropdown",
                                default_value = "toughness_bar_auto_hp",
                                tooltip       = "toughness_bar_dropdown_tooltip",
                                options       = {
                                    { text = "toughness_bar_auto_hp_text",       value = "toughness_bar_auto_hp_text" },
                                    { text = "toughness_bar_auto_hp",            value = "toughness_bar_auto_hp" },
                                    { text = "toughness_bar_always_hp_text",     value = "toughness_bar_always_hp_text" },
                                    { text = "toughness_bar_always_hp",          value = "toughness_bar_always_hp" },
                                    { text = "toughness_bar_always_text_always", value = "toughness_bar_always_text_always" },
                                    { text = "toughness_bar_always",             value = "toughness_bar_always" },
                                    { text = "glossary_off",                     value = "toughness_bar_disabled" },
                                }
                            },
                        }
                    },

                    ------------------------------------------------------------------
                    -- Ability Timers
                    ------------------------------------------------------------------
                    {
                        setting_id  = "timer_settings",
                        type        = "group",
                        sub_widgets = {
                            {
                                setting_id    = "timer_sound_enabled",
                                type          = "dropdown",
                                default_value = "zealot",
                                tooltip       = "timer_sound_tooltip",
                                options       = {
                                    { text = "glossary_default",         value = "default" },   -- vanilla Darktide ability-ready sound
                                    { text = "timer_sound_zealot",       value = "zealot" },    -- zealot bolstering prayer
                                    { text = "timer_sound_blunt_shield", value = "shield" },    -- blunt shield sound
                                    { text = "timer_sound_item_tier3",   value = "item_tier3" } -- emperor's gift
                                },
                            },
                            {
                                setting_id    = "timer_buff_dropdown",
                                type          = "dropdown",
                                default_value = "all",
                                tooltip       = "timer_buff_dropdown_tooltip",
                                options       = {
                                    { text = "glossary_off",            value = "disabled" },
                                    { text = "timer_buff_ability_only", value = "ability" },
                                    { text = "timer_buff_all",          value = "all" },
                                },
                            },
                            {
                                setting_id    = "timer_cd_dropdown",
                                type          = "dropdown",
                                default_value = "single",
                                tooltip       = "timer_cd_dropdown_tooltip",
                                options       = {
                                    { text = "glossary_off",            value = "disabled" },
                                    { text = "timer_cd_single",         value = "single" },
                                    { text = "timer_cd_pips_single",    value = "pips_single" },
                                    { text = "timer_cd_count_single",   value = "count_single" },
                                    { text = "timer_cd_single_colored", value = "single_colored" },
                                },
                            },
                        }
                    },
                },
            },
            {
                setting_id  = "casting_supergroup",
                type        = "group",
                sub_widgets = {
                    ------------------------------------------------------------------
                    -- Charge
                    ------------------------------------------------------------------
                    {
                        setting_id  = "charge_settings",
                        type        = "group",
                        sub_widgets = {
                            { setting_id = "charge_perilous_enabled", type = "checkbox", default_value = true },
                            { setting_id = "charge_kills_enabled",    type = "checkbox", default_value = true },
                            { setting_id = "charge_other_enabled",    type = "checkbox", default_value = true },
                        }
                    },
                    ------------------------------------------------------------------
                    -- Peril
                    ------------------------------------------------------------------
                    {
                        setting_id  = "peril_settings",
                        type        = "group",
                        sub_widgets = {
                            { setting_id = "peril_label_enabled",     type = "checkbox", default_value = true },
                            {
                                setting_id    = "peril_bar_dropdown",
                                type          = "dropdown",
                                default_value = "peril_lightning_enabled",
                                tooltip       = "peril_tooltip",
                                options       = {
                                    { text = "peril_lightning_enabled", value = "peril_lightning_enabled" },
                                    { text = "peril_bar_enabled",       value = "peril_bar_enabled" },
                                    { text = "glossary_off",            value = "peril_bar_disabled" },
                                }
                            },
                            { setting_id = "peril_crosshair_enabled", type = "checkbox", default_value = false, tooltip = "peril_crosshair_tooltip" },
                        }
                    },
                },
            },
            {
                setting_id  = "supplies_supergroup",
                type        = "group",
                sub_widgets = {
                    ------------------------------------------------------------------
                    -- Munitions
                    ------------------------------------------------------------------
                    {
                        setting_id  = "munitions_settings",
                        type        = "group",
                        sub_widgets = {
                            {
                                setting_id    = "grenade_bar_dropdown",
                                type          = "dropdown",
                                default_value = "grenade_hide_full_compact",
                                tooltip       = "grenade_bar_dropdown_tooltip",
                                options       = {
                                    { text = "grenade_hide_full_compact",  value = "grenade_hide_full_compact" },
                                    { text = "grenade_hide_full",          value = "grenade_hide_full" },
                                    { text = "grenade_hide_empty_compact", value = "grenade_hide_empty_compact" },
                                    { text = "grenade_hide_empty",         value = "grenade_hide_empty" },
                                    { text = "glossary_off",               value = "grenade_disabled" },
                                },
                            },
                            {
                                setting_id    = "ammo_clip_dropdown",
                                type          = "dropdown",
                                default_value = "ammo_clip_bar_forecast",
                                tooltip       = "ammo_clip_dropdown_tooltip",
                                options       = {
                                    { text = "ammo_clip_bar_text",            value = "ammo_clip_bar_text" },
                                    { text = "ammo_clip_bar_forecast",        value = "ammo_clip_bar_forecast" },
                                    { text = "ammo_clip_bar",                 value = "ammo_clip_bar" },
                                    { text = "ammo_clip_text",                value = "ammo_clip_text" },
                                    { text = "ammo_clip_forecast",            value = "ammo_clip_forecast" },
                                    { text = "ammo_clip_bar_text_always",     value = "ammo_clip_bar_text_always" },
                                    { text = "ammo_clip_bar_forecast_always", value = "ammo_clip_bar_forecast_always" },
                                    { text = "ammo_clip_bar_always",          value = "ammo_clip_bar_always" },
                                    { text = "ammo_clip_text_always",         value = "ammo_clip_text_always" },
                                    { text = "ammo_clip_forecast_always",     value = "ammo_clip_forecast_always" },
                                    { text = "ammo_clip_bar_forecast_ads",    value = "ammo_clip_bar_forecast_ads" },
                                    { text = "ammo_clip_bar_ads",             value = "ammo_clip_bar_ads" },
                                    { text = "glossary_off",                  value = "ammo_clip_disabled" },
                                },
                            },
                            {
                                setting_id    = "ammo_reserve_dropdown",
                                type          = "dropdown",
                                default_value = "ammo_total_percent_auto",
                                tooltip       = "ammo_reserve_dropdown_tooltip",
                                options       = {
                                    { text = "ammo_reserve_percent_auto",    value = "ammo_reserve_percent_auto" },
                                    { text = "ammo_reserve_actual_auto",     value = "ammo_reserve_actual_auto" },
                                    { text = "ammo_reserve_forecast_auto",   value = "ammo_reserve_forecast_auto" },
                                    { text = "ammo_total_percent_auto",      value = "ammo_total_percent_auto" },
                                    { text = "ammo_reserve_percent_always",  value = "ammo_reserve_percent_always" },
                                    { text = "ammo_reserve_actual_always",   value = "ammo_reserve_actual_always" },
                                    { text = "ammo_reserve_forecast_always", value = "ammo_reserve_forecast_always" },
                                    { text = "ammo_total_percent_always",    value = "ammo_total_percent_always" },
                                    { text = "glossary_off",                 value = "ammo_reserve_disabled" },
                                },
                            },
                        }
                    },

                    ------------------------------------------------------------------
                    -- Pocketables (uses Ring HUD palette + colored localization)
                    ------------------------------------------------------------------
                    {
                        setting_id  = "pocketable_settings",
                        type        = "group",
                        sub_widgets = {
                            {
                                setting_id    = "pocketable_visibility_dropdown",
                                type          = "dropdown",
                                default_value = "pocketable_contextual",
                                options       = {
                                    { text = "glossary_dynamic", value = "pocketable_contextual" },
                                    { text = "glossary_on",      value = "pocketable_always" },
                                    { text = "glossary_off",     value = "pocketable_disabled" },
                                }
                            },
                            { setting_id = "ammo_cache_color",    type = "dropdown", default_value = "SPEED_BLUE",   options = _palette_options() },
                            { setting_id = "medical_crate_color", type = "dropdown", default_value = "HEALTH_GREEN", options = _palette_options() },
                        }
                    },
                },
            },
            {
                setting_id  = "team_supergroup",
                type        = "group",
                sub_widgets = {
                    ------------------------------------------------------------------
                    -- Team HUD
                    ------------------------------------------------------------------
                    {
                        setting_id  = "team_hud_settings",
                        type        = "group",
                        sub_widgets = {
                            {
                                setting_id    = "team_hud_mode",
                                type          = "dropdown",
                                default_value = "team_hud_floating_thin",
                                tooltip       = "team_hud_mode_tooltip",
                                options       = {
                                    { text = "glossary_default",          value = "team_hud_disabled" },
                                    { text = "team_hud_docked",           value = "team_hud_docked" },
                                    { text = "team_hud_floating",         value = "team_hud_floating" },
                                    { text = "team_hud_floating_docked",  value = "team_hud_floating_docked" },
                                    { text = "team_hud_floating_thin",    value = "team_hud_floating_thin" },
                                    { text = "team_hud_floating_vanilla", value = "team_hud_floating_vanilla" },
                                },
                            },
                            {
                                setting_id      = "team_tiles_scale",
                                localize        = false,
                                title           = mod:localize("glossary_hud_scale"),
                                text            = mod:localize("glossary_hud_scale"),
                                type            = "numeric",
                                default_value   = 0.8,
                                range           = { 0.5, 2.0 },
                                decimals_number = 1,
                            },
                            {
                                setting_id    = "team_hp_bar",
                                type          = "dropdown",
                                default_value = "team_hp_bar_context_text_off",
                                options       = {
                                    { text = "glossary_off",                     value = "team_hp_disabled" },
                                    { text = "team_hp_bar_always_text_off",      value = "team_hp_bar_always_text_off" },
                                    { text = "team_hp_bar_always_text_context",  value = "team_hp_bar_always_text_context" },
                                    { text = "team_hp_bar_context_text_off",     value = "team_hp_bar_context_text_off" },
                                    { text = "team_hp_bar_context_text_context", value = "team_hp_bar_context_text_context" },
                                },
                            },

                        },
                    },
                    {
                        setting_id  = "team_docked_position",
                        type        = "group",
                        tooltip     = "team_docked_position_tooltip",
                        sub_widgets = {
                            {
                                setting_id      = "team_hud_offset_x",
                                localize        = false,
                                title           = mod:localize("glossary_x"),
                                text            = mod:localize("glossary_x"),
                                type            = "numeric",
                                default_value   = 0,
                                range           = { -800, 800 },
                                decimals_number = 0,
                                step_size_value = 5,
                            },
                            {
                                setting_id      = "team_hud_offset_y",
                                localize        = false,
                                title           = mod:localize("glossary_y"),
                                text            = mod:localize("glossary_y"),
                                type            = "numeric",
                                default_value   = 0,
                                range           = { -800, 800 },
                                decimals_number = 0,
                                step_size_value = 5,
                            },
                            {
                                setting_id    = "team_docked_axis",
                                type          = "dropdown",
                                default_value = "vertical",
                                options       = {
                                    { text = "team_docked_axis_vertical",   value = "vertical" },
                                    { text = "team_docked_axis_horizontal", value = "horizontal" },
                                },
                            },
                        },
                    },
                    ------------------------------------------------------------------
                    -- Team HUD Detail
                    ------------------------------------------------------------------
                    {
                        setting_id  = "team_hud_detail",
                        type        = "group",
                        sub_widgets = {
                            {
                                setting_id    = "team_name_icon",
                                type          = "dropdown",
                                default_value = "name0_icon1_status1",
                                options       = {
                                    { text = "glossary_off",        value = "name0_icon0_status0" }, -- nameplate no name, archetype icon in name, status icons DT default
                                    { text = "name0_icon0_status1", value = "name0_icon0_status1" }, -- nameplate no name, archetype icon in name, status icons special
                                    { text = "name1_icon0_status0", value = "name1_icon0_status0" }, -- nameplate shortname, archetype icon in name, status icons DT default
                                    { text = "name0_icon1_status0", value = "name0_icon1_status0" }, -- nameplate no name, archetype icon big, status icons DT default
                                    { text = "name1_icon0_status1", value = "name1_icon0_status1" }, -- nameplate shortname, archetype icon in name, status icons special
                                    { text = "name0_icon1_status1", value = "name0_icon1_status1" }, -- nameplate no name, archetype icon big, status icons special
                                    { text = "name1_icon1_status0", value = "name1_icon1_status0" }, -- nameplate shortname, archetype icon big, status icons DT default
                                    { text = "name1_icon1_status1", value = "name1_icon1_status1" }, -- nameplate shortname, archetype icon big, status icons special
                                },
                            },
                            {
                                setting_id    = "team_pockets",
                                type          = "dropdown",
                                default_value = "team_pockets_context",
                                options       = {
                                    { text = "glossary_off",     value = "team_pockets_disabled" },
                                    { text = "glossary_on",      value = "team_pockets_always" },
                                    { text = "glossary_dynamic", value = "team_pockets_context" },
                                },
                            },
                            {
                                setting_id    = "team_munitions",
                                type          = "dropdown",
                                default_value = "team_munitions_ammo_context_cd_enabled",
                                options       = {
                                    { text = "glossary_off",                            value = "team_munitions_disabled" },
                                    { text = "team_munitions_ammo_context_cd_disabled", value = "team_munitions_ammo_context_cd_disabled" },
                                    { text = "team_munitions_ammo_always_cd_enabled",   value = "team_munitions_ammo_always_cd_enabled" },
                                    { text = "team_munitions_ammo_context_cd_enabled",  value = "team_munitions_ammo_context_cd_enabled" },
                                    { text = "team_munitions_ammo_always_cd_always",    value = "team_munitions_ammo_always_cd_always" },
                                },
                            },
                        },
                    },
                },
            },
            {
                setting_id  = "advanced_settings_supergroup",
                type        = "group",
                sub_widgets = {
                    {
                        setting_id = "open_advanced_settings",
                        type = "checkbox",
                        default_value = false,
                        sub_widgets = {
                            { setting_id = "offset_toughness_x",           type = "numeric", default_value = 0,                                         range = { -120, 120 },                           decimals_number = 0 },
                            { setting_id = "offset_toughness_y",           type = "numeric", default_value = 0,                                         range = { -120, 120 },                           decimals_number = 0 },
                            { setting_id = "ellipse_toughness",            type = "numeric", default_value = 1.0,                                       range = { 0.4, 2.0 },                            decimals_number = 2 },
                            { setting_id = "rotation_toughness",           type = "numeric", default_value = 0,                                         range = { -180, 180 },                           decimals_number = 0 },
                            { setting_id = "radius_toughness",             type = "numeric", default_value = mod.PLAYER_RING_RADIUS_DEFAULTS.toughness, range = mod.PLAYER_RING_RADIUS_LIMITS.toughness, decimals_number = 2 },
                            { setting_id = "offset_peril_x",               type = "numeric", default_value = 0,                                         range = { -120, 120 },                           decimals_number = 0 },
                            { setting_id = "offset_peril_y",               type = "numeric", default_value = 0,                                         range = { -120, 120 },                           decimals_number = 0 },
                            { setting_id = "ellipse_peril",                type = "numeric", default_value = 1.0,                                       range = { 0.4, 2.0 },                            decimals_number = 2 },
                            { setting_id = "rotation_peril",               type = "numeric", default_value = 0,                                         range = { -180, 180 },                           decimals_number = 0 },
                            { setting_id = "radius_peril",                 type = "numeric", default_value = mod.PLAYER_RING_RADIUS_DEFAULTS.peril,     range = mod.PLAYER_RING_RADIUS_LIMITS.peril,     decimals_number = 2 },
                            { setting_id = "offset_stamina_x",             type = "numeric", default_value = 0,                                         range = { -120, 120 },                           decimals_number = 0 },
                            { setting_id = "offset_stamina_y",             type = "numeric", default_value = 0,                                         range = { -120, 120 },                           decimals_number = 0 },
                            { setting_id = "ellipse_stamina",              type = "numeric", default_value = 1.0,                                       range = { 0.4, 2.0 },                            decimals_number = 2 },
                            { setting_id = "rotation_stamina",             type = "numeric", default_value = 0,                                         range = { -180, 180 },                           decimals_number = 0 },
                            { setting_id = "radius_stamina",               type = "numeric", default_value = mod.PLAYER_RING_RADIUS_DEFAULTS.stamina,   range = mod.PLAYER_RING_RADIUS_LIMITS.stamina,   decimals_number = 2 },
                            { setting_id = "offset_charge_x",              type = "numeric", default_value = 0,                                         range = { -120, 120 },                           decimals_number = 0 },
                            { setting_id = "offset_charge_y",              type = "numeric", default_value = 0,                                         range = { -120, 120 },                           decimals_number = 0 },
                            { setting_id = "ellipse_charge",               type = "numeric", default_value = 1.0,                                       range = { 0.4, 2.0 },                            decimals_number = 2 },
                            { setting_id = "rotation_charge",              type = "numeric", default_value = 0,                                         range = { -180, 180 },                           decimals_number = 0 },
                            { setting_id = "radius_charge",                type = "numeric", default_value = mod.PLAYER_RING_RADIUS_DEFAULTS.charge,    range = mod.PLAYER_RING_RADIUS_LIMITS.charge,    decimals_number = 2 },
                            { setting_id = "offset_dodge_x",               type = "numeric", default_value = 0,                                         range = { -120, 120 },                           decimals_number = 0 },
                            { setting_id = "offset_dodge_y",               type = "numeric", default_value = 0,                                         range = { -120, 120 },                           decimals_number = 0 },
                            { setting_id = "ellipse_dodge",                type = "numeric", default_value = 1.0,                                       range = { 0.4, 2.0 },                            decimals_number = 2 },
                            { setting_id = "rotation_dodge",               type = "numeric", default_value = 0,                                         range = { -180, 180 },                           decimals_number = 0 },
                            { setting_id = "radius_dodge",                 type = "numeric", default_value = mod.PLAYER_RING_RADIUS_DEFAULTS.dodge,     range = mod.PLAYER_RING_RADIUS_LIMITS.dodge,     decimals_number = 2 },
                            { setting_id = "offset_blitz_x",               type = "numeric", default_value = 0,                                         range = { -120, 120 },                           decimals_number = 0 },
                            { setting_id = "offset_blitz_y",               type = "numeric", default_value = 0,                                         range = { -120, 120 },                           decimals_number = 0 },
                            { setting_id = "ellipse_blitz",                type = "numeric", default_value = 1.0,                                       range = { 0.4, 2.0 },                            decimals_number = 2 },
                            { setting_id = "rotation_blitz",               type = "numeric", default_value = 0,                                         range = { -180, 180 },                           decimals_number = 0 },
                            { setting_id = "radius_blitz",                 type = "numeric", default_value = mod.PLAYER_RING_RADIUS_DEFAULTS.blitz,     range = mod.PLAYER_RING_RADIUS_LIMITS.blitz,     decimals_number = 2 },
                            { setting_id = "offset_talent_x",              type = "numeric", default_value = 0,                                         range = { -120, 120 },                           decimals_number = 0 },
                            { setting_id = "offset_talent_y",              type = "numeric", default_value = 0,                                         range = { -120, 120 },                           decimals_number = 0 },
                            { setting_id = "ellipse_talent",               type = "numeric", default_value = 1.0,                                       range = { 0.4, 2.0 },                            decimals_number = 2 },
                            { setting_id = "rotation_talent",              type = "numeric", default_value = 0,                                         range = { -180, 180 },                           decimals_number = 0 },
                            { setting_id = "radius_talent",                type = "numeric", default_value = mod.PLAYER_RING_RADIUS_DEFAULTS.talent,    range = mod.PLAYER_RING_RADIUS_LIMITS.talent,    decimals_number = 2 },
                            { setting_id = "offset_ammo_x",                type = "numeric", default_value = 0,                                         range = { -120, 120 },                           decimals_number = 0 },
                            { setting_id = "offset_ammo_y",                type = "numeric", default_value = 0,                                         range = { -120, 120 },                           decimals_number = 0 },
                            { setting_id = "ellipse_ammo",                 type = "numeric", default_value = 1.0,                                       range = { 0.4, 2.0 },                            decimals_number = 2 },
                            { setting_id = "rotation_ammo",                type = "numeric", default_value = 0,                                         range = { -180, 180 },                           decimals_number = 0 },
                            { setting_id = "radius_ammo",                  type = "numeric", default_value = mod.PLAYER_RING_RADIUS_DEFAULTS.ammo,      range = mod.PLAYER_RING_RADIUS_LIMITS.ammo,      decimals_number = 2 },
                            -- Player text and pocketable placement: X/Y only, applied to each element's scenegraph node.
                            -- Performance: settings declarations only; no runtime cost.
                            { setting_id = "offset_peril_text_x",          type = "numeric", default_value = 0,                                         range = { -120, 120 },                           decimals_number = 0 },
                            { setting_id = "offset_peril_text_y",          type = "numeric", default_value = 0,                                         range = { -120, 120 },                           decimals_number = 0 },
                            { setting_id = "offset_reserve_text_x",        type = "numeric", default_value = 0,                                         range = { -120, 120 },                           decimals_number = 0 },
                            { setting_id = "offset_reserve_text_y",        type = "numeric", default_value = 0,                                         range = { -120, 120 },                           decimals_number = 0 },
                            { setting_id = "offset_clip_text_x",           type = "numeric", default_value = 0,                                         range = { -120, 120 },                           decimals_number = 0 },
                            { setting_id = "offset_clip_text_y",           type = "numeric", default_value = 0,                                         range = { -120, 120 },                           decimals_number = 0 },
                            { setting_id = "offset_health_text_x",         type = "numeric", default_value = 0,                                         range = { -120, 120 },                           decimals_number = 0 },
                            { setting_id = "offset_health_text_y",         type = "numeric", default_value = 0,                                         range = { -120, 120 },                           decimals_number = 0 },
                            { setting_id = "offset_ability_text_x",        type = "numeric", default_value = 0,                                         range = { -120, 120 },                           decimals_number = 0 },
                            { setting_id = "offset_ability_text_y",        type = "numeric", default_value = 0,                                         range = { -120, 120 },                           decimals_number = 0 },
                            { setting_id = "offset_stimm_x",               type = "numeric", default_value = 0,                                         range = { -120, 120 },                           decimals_number = 0 },
                            { setting_id = "offset_stimm_y",               type = "numeric", default_value = 0,                                         range = { -120, 120 },                           decimals_number = 0 },
                            { setting_id = "offset_crate_x",               type = "numeric", default_value = 0,                                         range = { -120, 120 },                           decimals_number = 0 },
                            { setting_id = "offset_crate_y",               type = "numeric", default_value = 0,                                         range = { -120, 120 },                           decimals_number = 0 },
                            { setting_id = "team_health_off_x",            type = "numeric", default_value = 0,                                         range = { -200, 200 },                           decimals_number = 0 },
                            { setting_id = "team_health_off_y",            type = "numeric", default_value = 0,                                         range = { -200, 200 },                           decimals_number = 0 },
                            { setting_id = "team_health_scale",            type = "numeric", default_value = 1.0,                                       range = { 0.2, 3.0 },                            decimals_number = 2 },
                            { setting_id = "team_tough_off_x",             type = "numeric", default_value = 0,                                         range = { -200, 200 },                           decimals_number = 0 },
                            { setting_id = "team_tough_off_y",             type = "numeric", default_value = 0,                                         range = { -200, 200 },                           decimals_number = 0 },
                            { setting_id = "team_tough_scale",             type = "numeric", default_value = 1.0,                                       range = { 0.2, 3.0 },                            decimals_number = 2 },
                            { setting_id = "team_ammo_off_x",              type = "numeric", default_value = 0,                                         range = { -200, 200 },                           decimals_number = 0 },
                            { setting_id = "team_ammo_off_y",              type = "numeric", default_value = 0,                                         range = { -200, 200 },                           decimals_number = 0 },
                            { setting_id = "team_ammo_scale",              type = "numeric", default_value = 1.0,                                       range = { 0.2, 3.0 },                            decimals_number = 2 },
                            { setting_id = "team_ability_off_x",           type = "numeric", default_value = 0,                                         range = { -200, 200 },                           decimals_number = 0 },
                            { setting_id = "team_ability_off_y",           type = "numeric", default_value = 0,                                         range = { -200, 200 },                           decimals_number = 0 },
                            { setting_id = "team_ability_scale",           type = "numeric", default_value = 1.0,                                       range = { 0.2, 3.0 },                            decimals_number = 2 },
                            { setting_id = "team_name_off_x",              type = "numeric", default_value = 0,                                         range = { -200, 200 },                           decimals_number = 0 },
                            { setting_id = "team_name_off_y",              type = "numeric", default_value = 0,                                         range = { -200, 200 },                           decimals_number = 0 },
                            { setting_id = "team_name_scale",              type = "numeric", default_value = 1.0,                                       range = { 0.2, 3.0 },                            decimals_number = 2 },
                            { setting_id = "team_classicon_off_x",         type = "numeric", default_value = 0,                                         range = { -200, 200 },                           decimals_number = 0 },
                            { setting_id = "team_classicon_off_y",         type = "numeric", default_value = 0,                                         range = { -200, 200 },                           decimals_number = 0 },
                            { setting_id = "team_classicon_scale",         type = "numeric", default_value = 1.0,                                       range = { 0.2, 3.0 },                            decimals_number = 2 },
                            { setting_id = "team_statusicon_off_x",        type = "numeric", default_value = 0,                                         range = { -200, 200 },                           decimals_number = 0 },
                            { setting_id = "team_statusicon_off_y",        type = "numeric", default_value = 0,                                         range = { -200, 200 },                           decimals_number = 0 },
                            { setting_id = "team_statusicon_scale",        type = "numeric", default_value = 1.0,                                       range = { 0.2, 3.0 },                            decimals_number = 2 },
                            { setting_id = "team_grenade_off_x",           type = "numeric", default_value = 0,                                         range = { -200, 200 },                           decimals_number = 0 },
                            { setting_id = "team_grenade_off_y",           type = "numeric", default_value = 0,                                         range = { -200, 200 },                           decimals_number = 0 },
                            { setting_id = "team_grenade_scale",           type = "numeric", default_value = 1.0,                                       range = { 0.2, 3.0 },                            decimals_number = 2 },
                            { setting_id = "team_crate_off_x",             type = "numeric", default_value = 0,                                         range = { -200, 200 },                           decimals_number = 0 },
                            { setting_id = "team_crate_off_y",             type = "numeric", default_value = 0,                                         range = { -200, 200 },                           decimals_number = 0 },
                            { setting_id = "team_crate_scale",             type = "numeric", default_value = 1.0,                                       range = { 0.2, 3.0 },                            decimals_number = 2 },
                            { setting_id = "team_stimm_off_x",             type = "numeric", default_value = 0,                                         range = { -200, 200 },                           decimals_number = 0 },
                            { setting_id = "team_stimm_off_y",             type = "numeric", default_value = 0,                                         range = { -200, 200 },                           decimals_number = 0 },
                            { setting_id = "team_stimm_scale",             type = "numeric", default_value = 1.0,                                       range = { 0.2, 3.0 },                            decimals_number = 2 },
                            { setting_id = "team_health_docked_off_x",     type = "numeric", default_value = 0,                                         range = { -200, 200 },                           decimals_number = 0 },
                            { setting_id = "team_health_docked_off_y",     type = "numeric", default_value = 0,                                         range = { -200, 200 },                           decimals_number = 0 },
                            { setting_id = "team_health_docked_scale",     type = "numeric", default_value = 1.0,                                       range = { 0.2, 3.0 },                            decimals_number = 2 },
                            { setting_id = "team_tough_docked_off_x",      type = "numeric", default_value = 0,                                         range = { -200, 200 },                           decimals_number = 0 },
                            { setting_id = "team_tough_docked_off_y",      type = "numeric", default_value = 0,                                         range = { -200, 200 },                           decimals_number = 0 },
                            { setting_id = "team_tough_docked_scale",      type = "numeric", default_value = 1.0,                                       range = { 0.2, 3.0 },                            decimals_number = 2 },
                            { setting_id = "team_ammo_docked_off_x",       type = "numeric", default_value = 0,                                         range = { -200, 200 },                           decimals_number = 0 },
                            { setting_id = "team_ammo_docked_off_y",       type = "numeric", default_value = 0,                                         range = { -200, 200 },                           decimals_number = 0 },
                            { setting_id = "team_ammo_docked_scale",       type = "numeric", default_value = 1.0,                                       range = { 0.2, 3.0 },                            decimals_number = 2 },
                            { setting_id = "team_ability_docked_off_x",    type = "numeric", default_value = 0,                                         range = { -200, 200 },                           decimals_number = 0 },
                            { setting_id = "team_ability_docked_off_y",    type = "numeric", default_value = 0,                                         range = { -200, 200 },                           decimals_number = 0 },
                            { setting_id = "team_ability_docked_scale",    type = "numeric", default_value = 1.0,                                       range = { 0.2, 3.0 },                            decimals_number = 2 },
                            { setting_id = "team_name_docked_off_x",       type = "numeric", default_value = 0,                                         range = { -200, 200 },                           decimals_number = 0 },
                            { setting_id = "team_name_docked_off_y",       type = "numeric", default_value = 0,                                         range = { -200, 200 },                           decimals_number = 0 },
                            { setting_id = "team_name_docked_scale",       type = "numeric", default_value = 1.0,                                       range = { 0.2, 3.0 },                            decimals_number = 2 },
                            { setting_id = "team_classicon_docked_off_x",  type = "numeric", default_value = 0,                                         range = { -200, 200 },                           decimals_number = 0 },
                            { setting_id = "team_classicon_docked_off_y",  type = "numeric", default_value = 0,                                         range = { -200, 200 },                           decimals_number = 0 },
                            { setting_id = "team_classicon_docked_scale",  type = "numeric", default_value = 1.0,                                       range = { 0.2, 3.0 },                            decimals_number = 2 },
                            { setting_id = "team_statusicon_docked_off_x", type = "numeric", default_value = 0,                                         range = { -200, 200 },                           decimals_number = 0 },
                            { setting_id = "team_statusicon_docked_off_y", type = "numeric", default_value = 0,                                         range = { -200, 200 },                           decimals_number = 0 },
                            { setting_id = "team_statusicon_docked_scale", type = "numeric", default_value = 1.0,                                       range = { 0.2, 3.0 },                            decimals_number = 2 },
                            { setting_id = "team_grenade_docked_off_x",    type = "numeric", default_value = 0,                                         range = { -200, 200 },                           decimals_number = 0 },
                            { setting_id = "team_grenade_docked_off_y",    type = "numeric", default_value = 0,                                         range = { -200, 200 },                           decimals_number = 0 },
                            { setting_id = "team_grenade_docked_scale",    type = "numeric", default_value = 1.0,                                       range = { 0.2, 3.0 },                            decimals_number = 2 },
                            { setting_id = "team_crate_docked_off_x",      type = "numeric", default_value = 0,                                         range = { -200, 200 },                           decimals_number = 0 },
                            { setting_id = "team_crate_docked_off_y",      type = "numeric", default_value = 0,                                         range = { -200, 200 },                           decimals_number = 0 },
                            { setting_id = "team_crate_docked_scale",      type = "numeric", default_value = 1.0,                                       range = { 0.2, 3.0 },                            decimals_number = 2 },
                            { setting_id = "team_stimm_docked_off_x",      type = "numeric", default_value = 0,                                         range = { -200, 200 },                           decimals_number = 0 },
                            { setting_id = "team_stimm_docked_off_y",      type = "numeric", default_value = 0,                                         range = { -200, 200 },                           decimals_number = 0 },
                            { setting_id = "team_stimm_docked_scale",      type = "numeric", default_value = 1.0,                                       range = { 0.2, 3.0 },                            decimals_number = 2 },
                        },
                    },
                },
            },
        }, -- widgets
    },     -- options
}

return DATA
