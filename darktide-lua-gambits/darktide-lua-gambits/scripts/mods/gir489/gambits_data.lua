local mod = get_mod("darktide-lua-gambits")

-- Auto Guard Whitelist: per-unit + per-tier (Regular/Elite/Specialist/Boss/
-- Other) on/off toggles for whether auto-guard/parry reacts to that enemy's
-- attacks at all. setting_ids/categorization here must stay in sync with
-- melee_defense.lua's own guard_whitelist.breed_to_id/categories -- that
-- file is the one actually enforcing this at runtime; this table only exists
-- to build the settings UI + labels (kept as a separate copy rather than a
-- shared require, matching how every other setting's label already lives
-- in gambits_data.lua/gambits_localization.lua while its behavior lives
-- elsewhere in this mod).
local WHITELIST_TABS = {
    { key = "regular", title = "Regular", units = {
        { id = "auto_guard_whitelist_armoured_groaner",    label = "Armoured Groaner" },
        { id = "auto_guard_whitelist_dreg_bruiser",        label = "Dreg Bruiser" },
        { id = "auto_guard_whitelist_dreg_ritualist",      label = "Dreg Ritualist" },
        { id = "auto_guard_whitelist_dreg_stalker",        label = "Dreg Stalker" },
        { id = "auto_guard_whitelist_groaner",             label = "Groaner" },
        { id = "auto_guard_whitelist_mutated_poxwalker",   label = "Mutated Poxwalker" },
        { id = "auto_guard_whitelist_poxwalker",           label = "Poxwalker" },
        { id = "auto_guard_whitelist_scab_bruiser",        label = "Scab Bruiser" },
        { id = "auto_guard_whitelist_scab_shooter",        label = "Scab Shooter" },
        { id = "auto_guard_whitelist_scab_stalker",        label = "Scab Stalker" },
        { id = "auto_guard_whitelist_tentacled_poxwalker", label = "Tentacled Poxwalker" },
    }},
    { key = "elite", title = "Elite", units = {
        { id = "auto_guard_whitelist_bulwark",             label = "Bulwark" },
        { id = "auto_guard_whitelist_crusher",              label = "Crusher" },
        { id = "auto_guard_whitelist_dreg_gunner",          label = "Dreg Gunner" },
        { id = "auto_guard_whitelist_dreg_rager",           label = "Dreg Rager" },
        { id = "auto_guard_whitelist_dreg_shotgunner",      label = "Dreg Shotgunner" },
        { id = "auto_guard_whitelist_dreg_vanguard",        label = "Dreg Vanguard" },
        { id = "auto_guard_whitelist_reaper",                label = "Reaper" },
        { id = "auto_guard_whitelist_scab_gunner",          label = "Scab Gunner" },
        { id = "auto_guard_whitelist_scab_mauler",          label = "Scab Mauler" },
        { id = "auto_guard_whitelist_scab_plasma_gunner",   label = "Scab Plasma Gunner" },
        { id = "auto_guard_whitelist_scab_radio_operator",  label = "Scab Radio Operator" },
        { id = "auto_guard_whitelist_scab_rager",           label = "Scab Rager" },
        { id = "auto_guard_whitelist_scab_shotgunner",      label = "Scab Shotgunner" },
        { id = "auto_guard_whitelist_scab_vanguard",        label = "Scab Vanguard" },
    }},
    { key = "specialist", title = "Specialist", units = {
        { id = "auto_guard_whitelist_armoured_poxhound", label = "Armoured Poxhound" },
        { id = "auto_guard_whitelist_dreg_tox_bomber",   label = "Dreg Tox Bomber" },
        { id = "auto_guard_whitelist_dreg_tox_flamer",   label = "Dreg Tox Flamer" },
        { id = "auto_guard_whitelist_mutant",            label = "Mutant" },
        { id = "auto_guard_whitelist_pox_hound",         label = "Pox Hound" },
        { id = "auto_guard_whitelist_poxburster",        label = "Poxburster" },
        { id = "auto_guard_whitelist_scab_bomber",       label = "Scab Bomber" },
        { id = "auto_guard_whitelist_scab_flamer",       label = "Scab Flamer" },
        { id = "auto_guard_whitelist_scab_sniper",       label = "Scab Sniper" },
        { id = "auto_guard_whitelist_scab_trapper",      label = "Scab Trapper" },
    }},
    { key = "boss", title = "Boss", units = {
        { id = "auto_guard_whitelist_admonition_champion", label = "Admonition Champion" },
        { id = "auto_guard_whitelist_beast_of_nurgle",      label = "Beast of Nurgle" },
        { id = "auto_guard_whitelist_chaos_spawn",          label = "Chaos Spawn" },
        { id = "auto_guard_whitelist_daemonhost",           label = "Daemonhost" },
        { id = "auto_guard_whitelist_pack_master",          label = "Pack Master" },
        { id = "auto_guard_whitelist_plague_ogryn",         label = "Plague Ogryn" },
        { id = "auto_guard_whitelist_rinda_karnak",         label = "Rinda Karnak" },
        { id = "auto_guard_whitelist_rodin_karnak",         label = "Rodin Karnak" },
        { id = "auto_guard_whitelist_scab_captain",         label = "Scab Captain" },
    }},
    -- No named units yet -- every enemy the game currently has resolved to
    -- Regular/Elite/Specialist/Boss above. Kept present (master toggle only)
    -- so the layout matches the requested design, with somewhere to add a
    -- unit later without a structural change.
    { key = "other", title = "Other", units = {} },
}

local function make_whitelist_group(tab_def)
    local sub_widgets = {
        {
            setting_id = "auto_guard_whitelist_master_" .. tab_def.key,
            type = "checkbox",
            default_value = true,
        },
    }
    for _, unit in ipairs(tab_def.units) do
        sub_widgets[#sub_widgets + 1] = {
            setting_id = unit.id,
            type = "checkbox",
            default_value = true,
        }
    end
    return {
        setting_id = "auto_guard_whitelist_group_" .. tab_def.key,
        type = "group",
        title = tab_def.title,
        localize = false,
        sub_widgets = sub_widgets,
    }
end

local priority_options = {
    { text = "Off", value = 0  },
    { text = "1",   value = 1  },
    { text = "2",   value = 2  },
    { text = "3",   value = 3  },
    { text = "4",   value = 4  },
    { text = "5",   value = 5  },
    { text = "6",   value = 6  },
    { text = "7",   value = 7  },
    { text = "8",   value = 8  },
    { text = "9",   value = 9  },
    { text = "10",  value = 10 },
    { text = "11",  value = 11 },
    { text = "12",  value = 12 },
    { text = "13",  value = 13 },
    { text = "14",  value = 14 },
    { text = "15",  value = 15 },
}

local aim_zone_options = {
    { text = "Head",            value = "head"            },
    { text = "Neck",            value = "neck"            },
    { text = "Torso",           value = "torso"           },
    { text = "Groin",           value = "groin"           },
    { text = "Upper Left Arm",  value = "upper_left_arm"  },
    { text = "Lower Left Arm",  value = "lower_left_arm"  },
    { text = "Upper Right Arm", value = "upper_right_arm" },
    { text = "Lower Right Arm", value = "lower_right_arm" },
    { text = "Upper Left Leg",  value = "upper_left_leg"  },
    { text = "Lower Left Leg",  value = "lower_left_leg"  },
    { text = "Upper Right Leg", value = "upper_right_leg" },
    { text = "Lower Right Leg", value = "lower_right_leg" },
}

local profile_options = {
    { text = "AutoClass",         value = "auto"    },
    { text = "CustomClass",       value = "custom"  },
    { text = "VeteranClass",      value = "veteran" },
    { text = "ZealotClass",       value = "zealot"  },
    { text = "PsykerClass",       value = "psyker"  },
    { text = "OgrynClass",        value = "ogryn"   },
    { text = "ArbitratorClass",   value = "adamant" },
    { text = "BrokerClass",       value = "broker"   },
    { text = "SkitariiClass",     value = "skitarii" },
}

local box_shape_options = {
    { text = "psyker_mark_box_shape_rectangle", value = "rectangle" },
    { text = "psyker_mark_box_shape_square",    value = "square"    },
    { text = "psyker_mark_box_shape_circle",    value = "circle"    },
    { text = "psyker_mark_box_shape_oval",      value = "oval"      },
    { text = "psyker_mark_box_shape_triangle",  value = "triangle"  },
    { text = "psyker_mark_box_shape_diamond",   value = "diamond"   },
}

local function make_target_widgets(prefix, d)
    return {
        { setting_id = prefix.."target_bosses",         type = "dropdown", options = priority_options, default_value = d.bosses         },
        { setting_id = prefix.."target_berzerkers",     type = "dropdown", options = priority_options, default_value = d.berzerkers     },
        { setting_id = prefix.."target_hounds",         type = "dropdown", options = priority_options, default_value = d.hounds         },
        { setting_id = prefix.."target_netgunners",     type = "dropdown", options = priority_options, default_value = d.netgunners     },
        { setting_id = prefix.."target_flamers",        type = "dropdown", options = priority_options, default_value = d.flamers        },
        { setting_id = prefix.."target_snipers",        type = "dropdown", options = priority_options, default_value = d.snipers        },
        { setting_id = prefix.."target_bombers",        type = "dropdown", options = priority_options, default_value = d.bombers        },
        { setting_id = prefix.."target_poxwalkers",     type = "dropdown", options = priority_options, default_value = d.poxwalkers     },
        { setting_id = prefix.."target_gunners",        type = "dropdown", options = priority_options, default_value = d.gunners        },
        { setting_id = prefix.."target_mutants",        type = "dropdown", options = priority_options, default_value = d.mutants        },
        { setting_id = prefix.."target_crushers",       type = "dropdown", options = priority_options, default_value = d.crushers       },
        { setting_id = prefix.."target_bulwarks",       type = "dropdown", options = priority_options, default_value = d.bulwarks       },
        { setting_id = prefix.."target_vanguards",       type = "dropdown", options = priority_options, default_value = d.vanguards      },
        { setting_id = prefix.."target_dreg_vanguards",  type = "dropdown", options = priority_options, default_value = d.dreg_vanguards },
        { setting_id = prefix.."target_reapers",        type = "dropdown", options = priority_options, default_value = d.reapers        },
        { setting_id = prefix.."target_mauler",         type = "dropdown", options = priority_options, default_value = d.mauler         },
        { setting_id = prefix.."target_melee_regular",  type = "dropdown", options = priority_options, default_value = d.melee_regular  },
        { setting_id = prefix.."target_ranged_regular", type = "dropdown", options = priority_options, default_value = d.ranged_regular },
    }
end

-- Per-class default priorities.
-- Veteran: ranged specialist — punishes snipers/trappers/hounds hardest.
-- Zealot:  melee rusher — prioritises threats that pin or charge.
-- Psyker:  glass cannon — avoids being grabbed; snipers/trappers lethal.
-- Ogryn:   slow tank — specials exploit the lack of mobility.
local CLASS_DEFAULTS = {
    veteran = { bosses=2, berzerkers=8, hounds=12, netgunners=13, flamers=7, snipers=15, bombers=11, poxwalkers=14, gunners=9, mutants=6, crushers=2, bulwarks=5, vanguards=0, dreg_vanguards=0, reapers=10, mauler=4, melee_regular=0, ranged_regular=0 },
    zealot  = { bosses=2, berzerkers=8, hounds=12, netgunners=13, flamers=7, snipers=15, bombers=11, poxwalkers=14, gunners=9, mutants=6, crushers=2, bulwarks=5, vanguards=0, dreg_vanguards=0, reapers=10, mauler=4, melee_regular=0, ranged_regular=0 },
    psyker  = { bosses=2, berzerkers=8, hounds=12, netgunners=13, flamers=7, snipers=15, bombers=11, poxwalkers=14, gunners=9, mutants=6, crushers=2, bulwarks=5, vanguards=0, dreg_vanguards=0, reapers=10, mauler=4, melee_regular=0, ranged_regular=0 },
    ogryn   = { bosses=4, berzerkers=8, hounds=12, netgunners=13, flamers=7, snipers=15, bombers=11, poxwalkers=14, gunners=9, mutants=6, crushers=0, bulwarks=5, vanguards=0, dreg_vanguards=0, reapers=10, mauler=0, melee_regular=0, ranged_regular=3 },
    skitarii = { bosses=2, berzerkers=8, hounds=12, netgunners=13, flamers=7, snipers=15, bombers=11, poxwalkers=14, gunners=9, mutants=6, crushers=2, bulwarks=5, vanguards=0, dreg_vanguards=0, reapers=10, mauler=4, melee_regular=0, ranged_regular=0 },
}

return {
    name = mod:localize("mod_name"),
    description = mod:localize("mod_description"),
    is_togglable = true,
    options = {
        widgets = {
            {
                setting_id = "general_settings",
                type = "group",
                sub_widgets = {
                    {
                        setting_id = "general_settings_core",
                        type = "group",
                        title = "General",
                        localize = false,
                        sub_widgets = {
                            {
                                setting_id = "enable_fov_check",
                                type = "checkbox",
                                default_value = true
                            },
                            {
                                setting_id = "fov_angle",
                                type = "numeric",
                                default_value = 90,
                                range = { 10, 360 }
                            },
                            {
                                setting_id = "enable_hard_lock",
                                type = "checkbox",
                                default_value = false
                            },
                            {
                                setting_id = "use_mouse2_fallback",
                                type = "checkbox",
                                default_value = true
                            },
                            {
                                setting_id = "use_custom_aim_key",
                                type = "keybind",
                                default_value = {},
                                keybind_global = true,
                                keybind_trigger = "held",
                                keybind_type = "function_call",
                                function_name = "toggle_aim"
                            },
                            {
                                setting_id = "use_custom_aim_key_2",
                                type = "keybind",
                                default_value = {},
                                keybind_global = true,
                                keybind_trigger = "held",
                                keybind_type = "function_call",
                                function_name = "toggle_aim_2"
                            },
                            {
                                setting_id = "disable_when_teammates_are_dead",
                                type = "checkbox",
                                default_value = true,
                                localize = true
                            },
                            {
                                setting_id = "require_main_weapon",
                                type = "checkbox",
                                default_value = true,
                                localize = true
                            },
                            {
                                setting_id = "enable_spread_compensation",
                                type = "checkbox",
                                default_value = true
                            },
                            {
                                setting_id = "priority_profile",
                                type = "dropdown",
                                options = profile_options,
                                default_value = "auto"
                            },
                        }
                    },
                    {
                        setting_id = "general_settings_smooth_aim",
                        type = "group",
                        title = "Smooth Aim",
                        localize = false,
                        sub_widgets = {
                            {
                                setting_id = "enable_smooth_aim",
                                type = "checkbox",
                                default_value = false
                            },
                            {
                                setting_id = "smooth_aim_speed",
                                type = "numeric",
                                default_value = 90,
                                range = { 1, 360 }
                            },
                            {
                                setting_id = "smooth_aim_ease",
                                type = "numeric",
                                default_value = 8,
                                range = { 1, 20 }
                            },
                            {
                                setting_id = "smooth_aim_when_teammate_dead",
                                type = "checkbox",
                                default_value = false
                            },
                        }
                    },
                    {
                        setting_id = "general_settings_targeting_priority",
                        type = "group",
                        title = "Targeting Priority",
                        localize = false,
                        sub_widgets = {
                            {
                                setting_id = "crosshair_priority",
                                type = "checkbox",
                                default_value = false
                            },
                            {
                                setting_id = "prioritize_closest_distance",
                                type = "checkbox",
                                default_value = false
                            },
                        }
                    },
                    {
                        setting_id = "general_settings_projectile_prediction",
                        type = "group",
                        title = "Projectile Prediction",
                        localize = false,
                        sub_widgets = {
                            {
                                setting_id = "enable_projectile_lead",
                                type = "checkbox",
                                default_value = false
                            },
                            {
                                setting_id = "projectile_aim_zone",
                                type = "dropdown",
                                options = aim_zone_options,
                                default_value = "head"
                            },
                            {
                                setting_id = "projectile_lead_compensation_percent",
                                type = "numeric",
                                default_value = 0,
                                range = { -50, 50 }
                            },
                        }
                    },
                    {
                        setting_id = "general_settings_overrides",
                        type = "group",
                        title = "Overrides",
                        localize = false,
                        sub_widgets = {
                            {
                                setting_id = "prioritize_desperado_highlighted",
                                type = "checkbox",
                                default_value = false
                            },
                            {
                                setting_id = "desperado_override_duration",
                                type = "numeric",
                                default_value = 20,
                                range = { 20, 60 }
                            },
                            {
                                setting_id = "prioritize_psyker_marked",
                                type = "checkbox",
                                default_value = false
                            },
                            {
                                setting_id = "psyker_stop_override_at_stacks",
                                type = "numeric",
                                default_value = 15,
                                range = { 1, 25 }
                            },
                            {
                                setting_id = "psyker_mark_max_hp_percent",
                                type = "numeric",
                                default_value = 100,
                                range = { 1, 100 }
                            },
                            {
                                setting_id = "prioritize_toxined_targets",
                                type = "checkbox",
                                default_value = false
                            },
                            {
                                setting_id = "toxin_auto_lethal_stacks",
                                type = "checkbox",
                                default_value = false
                            },
                            {
                                setting_id = "toxin_auto_safety_margin",
                                type = "numeric",
                                default_value = 10,
                                range = { 0, 50 }
                            },
                            {
                                setting_id = "toxin_ignore_at_stacks",
                                type = "numeric",
                                default_value = 15,
                                range = { 1, 30 }
                            },
                            {
                                setting_id = "prioritize_adamant_pounced",
                                type = "checkbox",
                                default_value = false
                            },
                            {
                                setting_id = "adamant_pounce_override_without_tag",
                                type = "checkbox",
                                default_value = false
                            },
                        }
                    },
                    {
                        setting_id = "general_settings_debug",
                        type = "group",
                        title = "Debug",
                        localize = false,
                        sub_widgets = {
                            {
                                setting_id = "enable_projectile_lead_debug",
                                type = "checkbox",
                                default_value = false
                            },
                            {
                                setting_id = "gambits_debug_fire_mode",
                                type = "checkbox",
                                default_value = false
                            },
                            {
                                setting_id = "enable_weakspot_debug_scan",
                                type = "checkbox",
                                default_value = false
                            },
                            {
                                setting_id = "enable_timing_debug_scan",
                                type = "checkbox",
                                default_value = false
                            },
                        }
                    },
                }
            },
            {
                setting_id = "latency_settings",
                type = "group",
                sub_widgets = {
                    {
                        setting_id = "enable_latency_auto_adjust",
                        type = "checkbox",
                        default_value = true
                    },
                    {
                        setting_id = "latency_check_interval",
                        type = "numeric",
                        default_value = 0.5,
                        range = { 0.01, 1000 },
                        decimals_number = 2
                    },
                }
            },
            {
                setting_id = "triggerbot_settings",
                type = "group",
                sub_widgets = {
                    {
                        setting_id = "enable_triggerbot",
                        type = "checkbox",
                        default_value = true
                    },
                    {
                        setting_id = "triggerbot_require_main_weapon",
                        type = "checkbox",
                        default_value = false
                    },
                    {
                        setting_id = "triggerbot_use_raycast",
                        type = "checkbox",
                        default_value = true
                    },
                    {
                        setting_id = "triggerbot_weakspot_only",
                        type = "checkbox",
                        default_value = true
                    },
                    {
                        setting_id = "triggerbot_respect_priority",
                        type = "checkbox",
                        default_value = false
                    },
                    {
                        setting_id = "wait_for_crits",
                        type = "checkbox",
                        default_value = true
                    },
                    {
                        setting_id = "enable_tap_fire",
                        type = "checkbox",
                        default_value = false
                    },
                    {
                        setting_id = "trigger_min_interval_ms",
                        type = "numeric",
                        default_value = 1,
                        range = { 1, 1000 }
                    },
                    {
                        setting_id = "melee_attack_mode",
                        type = "dropdown",
                        default_value = "auto",
                        options = {
                            { text = "melee_attack_mode_auto",  value = "auto"  },
                            { text = "melee_attack_mode_light", value = "light" },
                            { text = "melee_attack_mode_heavy", value = "heavy" },
                        }
                    },
                    {
                        setting_id = "triggerbot_keybind",
                        type = "keybind",
                        default_value = {"extra_2"},
                        keybind_global = true,
                        keybind_trigger = "held",
                        keybind_type = "function_call",
                        function_name = "toggle_triggerbot"
                    },
                    {
                        setting_id = "triggerbot_keybind_2",
                        type = "keybind",
                        default_value = {},
                        keybind_global = true,
                        keybind_trigger = "held",
                        keybind_type = "function_call",
                        function_name = "toggle_triggerbot_2"
                    }
                }
            },
            {
                setting_id = "auto_guard_settings",
                type = "group",
                sub_widgets = {
                    {
                        setting_id = "enable_auto_guard",
                        type = "checkbox",
                        default_value = false
                    },
                    {
                        setting_id = "auto_guard_range",
                        type = "numeric",
                        default_value = 4,
                        range = { 1, 10 }
                    },
                    {
                        setting_id = "auto_guard_heavy_only",
                        type = "checkbox",
                        default_value = true
                    },
                    {
                        setting_id = "enable_parry_priority",
                        type = "checkbox",
                        default_value = false
                    },
                    {
                        setting_id = "enable_guard_facing_check",
                        type = "checkbox",
                        default_value = true
                    },
                    {
                        setting_id = "guard_facing_angle",
                        type = "numeric",
                        default_value = 100,
                        range = { 20, 180 }
                    },
                    {
                        setting_id = "enable_guard_targets_me_only",
                        type = "checkbox",
                        default_value = false
                    },
                    {
                        setting_id = "enable_guard_push_swarm",
                        type = "checkbox",
                        default_value = false
                    },
                    {
                        setting_id = "guard_push_swarm_threshold",
                        type = "numeric",
                        default_value = 3,
                        range = { 2, 8 }
                    },
                    {
                        setting_id = "guard_push_range",
                        type = "numeric",
                        default_value = 3,
                        range = { 1, 6 }
                    },
                }
            },
            {
                -- Its own tab (to the right of the main settings list, which
                -- includes Auto Guard Settings above): every top-level group
                -- in this file besides this one has no explicit `tab`, so
                -- they all collapse onto the one implicit default tab, and
                -- this becomes the only other, appearing after it.
                setting_id = "auto_guard_whitelist_settings",
                type = "group",
                tab = mod:localize("tab_auto_guard_whitelist"),
                sub_widgets = (function()
                    local groups = {}
                    for _, tab_def in ipairs(WHITELIST_TABS) do
                        groups[#groups + 1] = make_whitelist_group(tab_def)
                    end
                    return groups
                end)()
            },
            {
                setting_id = "no_interrupt_settings",
                type = "group",
                sub_widgets = {
                    {
                        setting_id = "enable_no_interrupt_input",
                        type = "checkbox",
                        default_value = false
                    },
                    {
                        setting_id = "no_interrupt_while_sprinting",
                        type = "checkbox",
                        default_value = true
                    },
                    {
                        setting_id = "no_interrupt_while_moving",
                        type = "checkbox",
                        default_value = false
                    },
                    {
                        setting_id = "no_interrupt_while_attacking",
                        type = "checkbox",
                        default_value = true
                    },
                }
            },
            {
                setting_id = "poxburster_settings",
                type = "group",
                sub_widgets = {
                    {
                        setting_id = "enable_poxburster_push",
                        type = "checkbox",
                        default_value = false
                    },
                    {
                        setting_id = "poxburster_push_delay_ms",
                        type = "numeric",
                        default_value = 0,
                        range = { 0, 1500 }
                    },
                }
            },
            {
                -- Psyker Disrupt Destiny mark visibility (psyker_mark_tag.lua).
                -- The box_color/name_color sub-groups each hold ONLY their
                -- three r/g/b sliders, nothing else -- Alfs_DMF_Extensions
                -- (installed separately) auto-detects any settings group made
                -- of exactly an r/g/b slider triplet and replaces it with a
                -- combined slider+live-preview-swatch widget, the same way it
                -- does for Fury of the Faithful Enhanced's own color group.
                -- Mixing in another widget would break that auto-detection.
                setting_id = "psyker_mark_tag_settings",
                type = "group",
                sub_widgets = {
                    {
                        setting_id = "psyker_mark_box_settings",
                        type = "group",
                        title = "Box",
                        localize = false,
                        sub_widgets = {
                            {
                                setting_id = "psyker_mark_box_enabled",
                                type = "checkbox",
                                default_value = true
                            },
                            {
                                setting_id = "psyker_mark_box_shape",
                                type = "dropdown",
                                default_value = "rectangle",
                                options = box_shape_options
                            },
                            {
                                setting_id = "psyker_mark_box_thickness",
                                type = "numeric",
                                default_value = 2,
                                range = { 1, 10 }
                            },
                            {
                                setting_id = "psyker_mark_box_size",
                                type = "numeric",
                                default_value = 1,
                                range = { 0.5, 3 },
                                decimals_number = 2
                            },
                        }
                    },
                    {
                        setting_id = "psyker_mark_box_color_settings",
                        type = "group",
                        title = "Box Color",
                        localize = false,
                        sub_widgets = {
                            {
                                setting_id = "psyker_mark_box_color_r",
                                type = "numeric",
                                default_value = 0,
                                range = { 0, 255 }
                            },
                            {
                                setting_id = "psyker_mark_box_color_g",
                                type = "numeric",
                                default_value = 220,
                                range = { 0, 255 }
                            },
                            {
                                setting_id = "psyker_mark_box_color_b",
                                type = "numeric",
                                default_value = 200,
                                range = { 0, 255 }
                            },
                        }
                    },
                    {
                        setting_id = "psyker_mark_name_settings",
                        type = "group",
                        title = "Name Tag",
                        localize = false,
                        sub_widgets = {
                            {
                                setting_id = "psyker_mark_name_enabled",
                                type = "checkbox",
                                default_value = true
                            },
                            {
                                setting_id = "psyker_mark_name_text_size",
                                type = "numeric",
                                default_value = 14,
                                range = { 8, 32 }
                            },
                            {
                                setting_id = "psyker_mark_name_font_weight",
                                type = "numeric",
                                default_value = 3,
                                range = { 1, 3 }
                            },
                        }
                    },
                    {
                        setting_id = "psyker_mark_name_color_settings",
                        type = "group",
                        title = "Name Tag Color",
                        localize = false,
                        sub_widgets = {
                            {
                                setting_id = "psyker_mark_name_color_r",
                                type = "numeric",
                                default_value = 200,
                                range = { 0, 255 }
                            },
                            {
                                setting_id = "psyker_mark_name_color_g",
                                type = "numeric",
                                default_value = 140,
                                range = { 0, 255 }
                            },
                            {
                                setting_id = "psyker_mark_name_color_b",
                                type = "numeric",
                                default_value = 255,
                                range = { 0, 255 }
                            },
                        }
                    },
                }
            },
            {
                -- "Custom" profile — the original per-enemy dropdowns.
                -- Only active when priority_profile == "custom" (or as
                -- the auto fallback when no archetype can be detected).
                setting_id = "priority_targets",
                type = "group",
                sub_widgets = make_target_widgets("", CLASS_DEFAULTS.veteran)
            },
            {
                setting_id = "veteran_profile_targets",
                type = "group",
                sub_widgets = make_target_widgets("veteran_", CLASS_DEFAULTS.veteran)
            },
            {
                setting_id = "zealot_profile_targets",
                type = "group",
                sub_widgets = make_target_widgets("zealot_", CLASS_DEFAULTS.zealot)
            },
            {
                setting_id = "psyker_profile_targets",
                type = "group",
                sub_widgets = make_target_widgets("psyker_", CLASS_DEFAULTS.psyker)
            },
            {
                setting_id = "ogryn_profile_targets",
                type = "group",
                sub_widgets = make_target_widgets("ogryn_", CLASS_DEFAULTS.ogryn)
            },
            {
                setting_id = "adamant_profile_targets",
                type = "group",
                sub_widgets = make_target_widgets("adamant_", CLASS_DEFAULTS.veteran)
            },
            {
                setting_id = "broker_profile_targets",
                type = "group",
                sub_widgets = make_target_widgets("broker_", CLASS_DEFAULTS.veteran)
            },
            {
                setting_id = "skitarii_profile_targets",
                type = "group",
                sub_widgets = make_target_widgets("skitarii_", CLASS_DEFAULTS.skitarii)
            },
        }
    }
}