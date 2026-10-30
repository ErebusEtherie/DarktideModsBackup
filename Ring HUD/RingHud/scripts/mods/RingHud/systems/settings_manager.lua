-- File: RingHud/scripts/mods/RingHud/systems/settings_manager.lua
local mod = get_mod("RingHud")
if not mod then return end

-- Cache all settings once at init. After this, only mutate via mod.on_setting_changed.
mod._settings = {
    show_all_hud_hotkey     = mod:get("show_all_hud_hotkey"),
    trigger_detection_range = mod:get("trigger_detection_range"),


    -- Advanced ring and team layout (cached once)
    offset_toughness_x             = mod:get("offset_toughness_x"),
    offset_toughness_y             = mod:get("offset_toughness_y"),
    ellipse_toughness              = mod:get("ellipse_toughness"),
    rotation_toughness             = mod:get("rotation_toughness"),
    offset_peril_x                 = mod:get("offset_peril_x"),
    offset_peril_y                 = mod:get("offset_peril_y"),
    ellipse_peril                  = mod:get("ellipse_peril"),
    rotation_peril                 = mod:get("rotation_peril"),
    offset_stamina_x               = mod:get("offset_stamina_x"),
    offset_stamina_y               = mod:get("offset_stamina_y"),
    ellipse_stamina                = mod:get("ellipse_stamina"),
    rotation_stamina               = mod:get("rotation_stamina"),
    offset_charge_x                = mod:get("offset_charge_x"),
    offset_charge_y                = mod:get("offset_charge_y"),
    ellipse_charge                 = mod:get("ellipse_charge"),
    rotation_charge                = mod:get("rotation_charge"),
    offset_dodge_x                 = mod:get("offset_dodge_x"),
    offset_dodge_y                 = mod:get("offset_dodge_y"),
    ellipse_dodge                  = mod:get("ellipse_dodge"),
    rotation_dodge                 = mod:get("rotation_dodge"),
    offset_blitz_x                 = mod:get("offset_blitz_x"),
    offset_blitz_y                 = mod:get("offset_blitz_y"),
    ellipse_blitz                  = mod:get("ellipse_blitz"),
    rotation_blitz                 = mod:get("rotation_blitz"),
    offset_talent_x                = mod:get("offset_talent_x"),
    offset_talent_y                = mod:get("offset_talent_y"),
    ellipse_talent                 = mod:get("ellipse_talent"),
    rotation_talent                = mod:get("rotation_talent"),
    offset_ammo_x                  = mod:get("offset_ammo_x"),
    offset_ammo_y                  = mod:get("offset_ammo_y"),
    ellipse_ammo                   = mod:get("ellipse_ammo"),
    rotation_ammo                  = mod:get("rotation_ammo"),
    offset_peril_text_x            = mod:get("offset_peril_text_x"),
    offset_peril_text_y            = mod:get("offset_peril_text_y"),
    offset_reserve_text_x          = mod:get("offset_reserve_text_x"),
    offset_reserve_text_y          = mod:get("offset_reserve_text_y"),
    offset_clip_text_x             = mod:get("offset_clip_text_x"),
    offset_clip_text_y             = mod:get("offset_clip_text_y"),
    offset_health_text_x           = mod:get("offset_health_text_x"),
    offset_health_text_y           = mod:get("offset_health_text_y"),
    offset_ability_text_x          = mod:get("offset_ability_text_x"),
    offset_ability_text_y          = mod:get("offset_ability_text_y"),
    offset_stimm_x                 = mod:get("offset_stimm_x"),
    offset_stimm_y                 = mod:get("offset_stimm_y"),
    offset_crate_x                 = mod:get("offset_crate_x"),
    offset_crate_y                 = mod:get("offset_crate_y"),
    team_health_off_x              = mod:get("team_health_off_x"),
    team_health_off_y              = mod:get("team_health_off_y"),
    team_health_scale              = mod:get("team_health_scale"),
    team_tough_off_x               = mod:get("team_tough_off_x"),
    team_tough_off_y               = mod:get("team_tough_off_y"),
    team_tough_scale               = mod:get("team_tough_scale"),
    team_ammo_off_x                = mod:get("team_ammo_off_x"),
    team_ammo_off_y                = mod:get("team_ammo_off_y"),
    team_ammo_scale                = mod:get("team_ammo_scale"),
    team_ability_off_x             = mod:get("team_ability_off_x"),
    team_ability_off_y             = mod:get("team_ability_off_y"),
    team_ability_scale             = mod:get("team_ability_scale"),
    team_name_off_x                = mod:get("team_name_off_x"),
    team_name_off_y                = mod:get("team_name_off_y"),
    team_name_scale                = mod:get("team_name_scale"),
    team_classicon_off_x           = mod:get("team_classicon_off_x"),
    team_classicon_off_y           = mod:get("team_classicon_off_y"),
    team_classicon_scale           = mod:get("team_classicon_scale"),
    team_statusicon_off_x          = mod:get("team_statusicon_off_x"),
    team_statusicon_off_y          = mod:get("team_statusicon_off_y"),
    team_statusicon_scale          = mod:get("team_statusicon_scale"),
    team_grenade_off_x             = mod:get("team_grenade_off_x"),
    team_grenade_off_y             = mod:get("team_grenade_off_y"),
    team_grenade_scale             = mod:get("team_grenade_scale"),
    team_crate_off_x               = mod:get("team_crate_off_x"),
    team_crate_off_y               = mod:get("team_crate_off_y"),
    team_crate_scale               = mod:get("team_crate_scale"),
    team_stimm_off_x               = mod:get("team_stimm_off_x"),
    team_stimm_off_y               = mod:get("team_stimm_off_y"),
    team_stimm_scale               = mod:get("team_stimm_scale"),
    team_health_docked_off_x       = mod:get("team_health_docked_off_x"),
    team_health_docked_off_y       = mod:get("team_health_docked_off_y"),
    team_health_docked_scale       = mod:get("team_health_docked_scale"),
    team_tough_docked_off_x        = mod:get("team_tough_docked_off_x"),
    team_tough_docked_off_y        = mod:get("team_tough_docked_off_y"),
    team_tough_docked_scale        = mod:get("team_tough_docked_scale"),
    team_ammo_docked_off_x         = mod:get("team_ammo_docked_off_x"),
    team_ammo_docked_off_y         = mod:get("team_ammo_docked_off_y"),
    team_ammo_docked_scale         = mod:get("team_ammo_docked_scale"),
    team_ability_docked_off_x      = mod:get("team_ability_docked_off_x"),
    team_ability_docked_off_y      = mod:get("team_ability_docked_off_y"),
    team_ability_docked_scale      = mod:get("team_ability_docked_scale"),
    team_name_docked_off_x         = mod:get("team_name_docked_off_x"),
    team_name_docked_off_y         = mod:get("team_name_docked_off_y"),
    team_name_docked_scale         = mod:get("team_name_docked_scale"),
    team_classicon_docked_off_x    = mod:get("team_classicon_docked_off_x"),
    team_classicon_docked_off_y    = mod:get("team_classicon_docked_off_y"),
    team_classicon_docked_scale    = mod:get("team_classicon_docked_scale"),
    team_statusicon_docked_off_x   = mod:get("team_statusicon_docked_off_x"),
    team_statusicon_docked_off_y   = mod:get("team_statusicon_docked_off_y"),
    team_statusicon_docked_scale   = mod:get("team_statusicon_docked_scale"),
    team_grenade_docked_off_x      = mod:get("team_grenade_docked_off_x"),
    team_grenade_docked_off_y      = mod:get("team_grenade_docked_off_y"),
    team_grenade_docked_scale      = mod:get("team_grenade_docked_scale"),
    team_crate_docked_off_x        = mod:get("team_crate_docked_off_x"),
    team_crate_docked_off_y        = mod:get("team_crate_docked_off_y"),
    team_crate_docked_scale        = mod:get("team_crate_docked_scale"),
    team_stimm_docked_off_x        = mod:get("team_stimm_docked_off_x"),
    team_stimm_docked_off_y        = mod:get("team_stimm_docked_off_y"),
    team_stimm_docked_scale        = mod:get("team_stimm_docked_scale"),

    -- Layout
    crosshair_shake_dropdown       = mod:get("crosshair_shake_dropdown"),
    ring_scale                     = mod:get("ring_scale"),
    ring_offset_bias               = mod:get("ring_offset_bias"),
    scanner_offset_bias_override   = mod:get("scanner_offset_bias_override"),
    player_hud_offset_x            = mod:get("player_hud_offset_x"),
    player_hud_offset_y            = mod:get("player_hud_offset_y"),
    player_hud_font                = mod:get("player_hud_font"),
    player_hud_text_size           = mod:get("player_hud_text_size"),
    player_hud_text_offset         = mod:get("player_hud_text_offset"),

    -- ADS behaviour
    ads_visibility_dropdown        = mod:get("ads_visibility_dropdown"),
    ads_scale_override             = mod:get("ads_scale_override"),
    ads_offset_bias_override       = mod:get("ads_offset_bias_override"),

    -- Survival
    toughness_bar_dropdown         = mod:get("toughness_bar_dropdown"),
    stamina_viz_threshold          = mod:get("stamina_viz_threshold"),
    dodge_viz_threshold            = mod:get("dodge_viz_threshold"),

    -- Peril
    peril_bar_dropdown             = mod:get("peril_bar_dropdown"),
    peril_label_enabled            = mod:get("peril_label_enabled"),
    peril_crosshair_enabled        = mod:get("peril_crosshair_enabled"),

    -- Munitions
    ammo_clip_dropdown             = mod:get("ammo_clip_dropdown"),
    ammo_reserve_dropdown          = mod:get("ammo_reserve_dropdown"),
    grenade_bar_dropdown           = mod:get("grenade_bar_dropdown"),

    -- Charge
    charge_perilous_enabled        = mod:get("charge_perilous_enabled"),
    charge_kills_enabled           = mod:get("charge_kills_enabled"),
    charge_other_enabled           = mod:get("charge_other_enabled"),

    -- Ability Timers
    timer_cd_dropdown              = mod:get("timer_cd_dropdown"),
    timer_buff_dropdown            = mod:get("timer_buff_dropdown"),
    timer_sound_enabled            = mod:get("timer_sound_enabled"), -- Mode string: "default" | "zealot" | "shield"

    -- Pocketables
    pocketable_visibility_dropdown = mod:get("pocketable_visibility_dropdown"),
    medical_crate_color            = mod:get("medical_crate_color"),
    ammo_cache_color               = mod:get("ammo_cache_color"),

    -- Team HUD
    team_hud_mode                  = mod:get("team_hud_mode"),

    team_tiles_scale               = mod:get("team_tiles_scale"),
    team_hp_bar                    = mod:get("team_hp_bar"),
    team_hud_offset_x              = mod:get("team_hud_offset_x"),
    team_hud_offset_y              = mod:get("team_hud_offset_y"),
    team_name_icon                 = mod:get("team_name_icon"),

    -- Team HUD Detail
    team_munitions                 = mod:get("team_munitions"),
    team_pockets                   = mod:get("team_pockets"),

    team_docked_axis               = mod:get("team_docked_axis"),

    -- Vanilla HUD Visibility
    hide_default_ability           = mod:get("hide_default_ability"),
    hide_default_weapons           = mod:get("hide_default_weapons"),
    hide_default_player            = mod:get("hide_default_player"),

    minimal_objective_feed_enabled = mod:get("minimal_objective_feed_enabled"),

    -- Tuning - Ring
    ring_bar_thickness             = mod:get("ring_bar_thickness"),
    radius_toughness               = mod:get("radius_toughness"),
    radius_peril                   = mod:get("radius_peril"),
    radius_stamina                 = mod:get("radius_stamina"),
    radius_charge                  = mod:get("radius_charge"),
    radius_dodge                   = mod:get("radius_dodge"),
    radius_blitz                   = mod:get("radius_blitz"),
    radius_talent                  = mod:get("radius_talent"),
    radius_ammo                    = mod:get("radius_ammo"),


    -- Tuning - Arc
    arc_toughness_pos = mod:get("arc_toughness_pos"),
    arc_toughness_len = mod:get("arc_toughness_len"),
    arc_peril_pos     = mod:get("arc_peril_pos"),
    arc_peril_len     = mod:get("arc_peril_len"),
    arc_stamina_pos   = mod:get("arc_stamina_pos"),
    arc_stamina_len   = mod:get("arc_stamina_len"),
    arc_charge_pos    = mod:get("arc_charge_pos"),
    arc_charge_len    = mod:get("arc_charge_len"),
    arc_dodge_pos     = mod:get("arc_dodge_pos"),
    arc_dodge_len     = mod:get("arc_dodge_len"),
    arc_blitz_pos     = mod:get("arc_blitz_pos"),
    arc_blitz_len     = mod:get("arc_blitz_len"),
    arc_talent_pos    = mod:get("arc_talent_pos"),
    arc_talent_len    = mod:get("arc_talent_len"),
    arc_ammo_pos      = mod:get("arc_ammo_pos"),
    arc_ammo_len      = mod:get("arc_ammo_len"),
}

-- Centralized settings change handler (the only one in the mod)
function mod.on_setting_changed(setting_id)
    -- DMF checkbox acts like an action, not a persistent mode.
    if setting_id == "open_advanced_settings" then
        if mod:get(setting_id) == true then
            mod:set(setting_id, false)
            if mod.open_advanced_editor then
                mod.open_advanced_editor()
            end
        end
        return
    end

    -- Update our live cache straight from DMF:
    mod._settings[setting_id] = mod:get(setting_id)

    -- Live retune only changes the existing scenegraph positions and elliptical
    -- style sizes; avoid destroying renderer materials for simple editor adjustments.
    if setting_id == "player_hud_offset_x" or setting_id == "player_hud_offset_y"
        or string.match(setting_id, "^offset_")
        or string.match(setting_id, "^ellipse_")
        or string.match(setting_id, "^rotation_")
        or string.match(setting_id, "^radius_") then
        mod._ringhud_needs_retune = true
    end

    -- Rebuild for structural/scale/font/arc changes. Some segmented features
    -- bake arc limits at definition/load time, so preserving rebuild is safest.
    if setting_id == "ring_scale" or setting_id == "ads_scale_override"
        or setting_id == "player_hud_font"
        or setting_id == "player_hud_text_size"
        or setting_id == "player_hud_text_offset"
        or string.match(setting_id, "^arc_")
        or setting_id == "ring_bar_thickness" then
        mod._ringhud_needs_rebuild = true
    end

    if setting_id == "timer_buff_dropdown" then
        mod._ringhud_needs_rebuild = true
    end

    if (string.sub(setting_id, 1, 5) == "team_" and string.match(setting_id, "_off_[xy]$"))
        or (string.sub(setting_id, 1, 5) == "team_" and string.match(setting_id, "_scale$")) then
        mod._teamhud_needs_rebuild = true
    end

    -- Hot-rebuild docked teammate tiles when their scale OR axis OR position changes.
    if setting_id == "team_tiles_scale" or setting_id == "team_docked_axis"
        or setting_id == "team_hud_offset_x" or setting_id == "team_hud_offset_y" then
        mod._teamhud_needs_rebuild = true
    end

    -- Kick any subsystems that adjust behaviour live.

    -- Floating teammate tiles (world markers, switching, etc.)
    local fm = rawget(mod, "floating_manager")
    if fm and fm.apply_settings then
        fm.apply_settings(setting_id)
    end

    -- Vanilla HUD visibility/tweaks (hide default HUD pieces, and chat node alignment)
    local vhm = rawget(mod, "VanillaHudManager")
    if vhm and vhm.apply_settings then
        vhm.apply_settings(setting_id)
    end

    -- Proximity-driven features (if any setting affects them)
    local prox = rawget(mod, "ProximitySystem")
    if prox and prox.apply_settings then
        prox.apply_settings(setting_id)
    end

    -- Name cache / composition options (if present)
    local nc = rawget(mod, "name_cache")
    if nc and nc.apply_settings then
        nc.apply_settings(nc, setting_id)
    end

    -- Notify the central ammo-visibility and pocketables-visibility policies
    -- when relevant knobs change (policy only, not layout).
    if setting_id == "ammo_reserve_dropdown"
        or setting_id == "team_munitions"
        or setting_id == "ads_visibility_dropdown"
        or setting_id == "pocketable_visibility_dropdown"
        or setting_id == "team_pockets"
        or setting_id == "toughness_bar_dropdown" -- Update THV cache
        or setting_id == "team_hp_bar"            -- Update THV cache
    then
        if mod.ammo_vis_on_setting_changed then
            mod.ammo_vis_on_setting_changed()
        end
        if mod.pockets_vis_on_setting_changed then
            mod.pockets_vis_on_setting_changed()
        end
        if mod.thv_on_setting_changed then
            mod.thv_on_setting_changed()
        end
    end

    -- Refresh vanilla assistance markers (suppression logic depends on mode + icon setting)
    if setting_id == "team_hud_mode" or setting_id == "team_name_icon" then
        if mod._refresh_assistance_markers_visibility then
            mod._refresh_assistance_markers_visibility()
        end
    end
end

-- Uses a direct table lookup to ensure the saved font still exists in the game.
local FontDefinitions = require("scripts/managers/ui/ui_fonts_definitions")
if FontDefinitions and type(FontDefinitions.fonts) == "table" then
    local current_font = mod._settings.player_hud_font
    if type(current_font) == "string" and current_font ~= "" and FontDefinitions.fonts[current_font] == nil then
        -- Force it back to a known safe default. mod:set triggers on_setting_changed which updates the cache.
        mod:set("player_hud_font", "proxima_nova_bold", true)
    end
end
