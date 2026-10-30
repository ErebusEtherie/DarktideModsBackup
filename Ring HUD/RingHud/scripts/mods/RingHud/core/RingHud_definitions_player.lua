-- File: RingHud/scripts/mods/RingHud/core/RingHud_definitions_player.lua
local mod = get_mod("RingHud")
if not mod then return {} end

mod:io_dofile("RingHud/scripts/mods/RingHud/systems/RingHud_colors")

local UIWorkspaceSettings      = require("scripts/settings/ui/ui_workspace_settings")
local UIWidget                 = require("scripts/managers/ui/ui_widget")
local UIFontSettings           = require("scripts/managers/ui/ui_font_settings")

local tonumber                 = tonumber
local table_clone              = table.clone
local create_widget_definition = UIWidget.create_definition

local ARGB                     = mod.PALETTE_ARGB255 or {}
local RGBA1                    = mod.PALETTE_RGBA1 or {}
setmetatable(ARGB, { __index = function() return { 255, 255, 255, 255 } end })
setmetatable(RGBA1, { __index = function() return { 1, 1, 1, 1 } end })

local function _effective_ring_scale()
    local overrides = mod._runtime_overrides
    if overrides and overrides.ring_scale ~= nil then
        return tonumber(overrides.ring_scale) or 1
    end
    return tonumber(mod._settings and mod._settings.ring_scale) or 1
end

local function _effective_font()
    local font = mod._settings and mod._settings.player_hud_font
    return (not font or font == "") and "proxima_nova_bold" or font
end

local function _effective_text_size(default_size)
    local user_size = tonumber(mod._settings and mod._settings.player_hud_text_size)
    return user_size and (user_size * _effective_ring_scale()) or default_size
end

local function _effective_text_offset()
    return tonumber(mod._settings and mod._settings.player_hud_text_offset) or 0
end

local s = _effective_ring_scale()
local custom_font = _effective_font()
local area_side = 240 * s
local u = area_side / 240
mod.scalable_unit = u

local size = { u * 240, u * 240 }
local offset_correction = u * 13.2
local vertical_offset = u * 39.6
local text_offset = u * 52.8
local outer_size_factor = 1.5
local inner_size_factor = 0.8
local outer_size = { size[1] * outer_size_factor, size[2] * outer_size_factor }
local inner_size = { size[1] * inner_size_factor, size[2] * inner_size_factor }

local user_text_offset_bias = _effective_text_offset() * u
local settings_x = (mod._settings and mod._settings.player_hud_offset_x) or 0
local settings_y = (mod._settings and mod._settings.player_hud_offset_y) or 0
local base_font_size = _effective_text_size(18 * u)

local function create_text_style(offset, align, color, font, font_size, custom_size)
    local style                     = table_clone(UIFontSettings.body_small)
    style.font_type                 = font or custom_font
    style.font_size                 = font_size or base_font_size
    style.drop_shadow               = true
    style.text_horizontal_alignment = align or "right"
    style.text_vertical_alignment   = "center"
    style.offset                    = offset
    if color then style.text_color = color end
    if custom_size then style.size = custom_size end
    return style
end

local percent_text_style      = create_text_style({ -(u * 55.8 + user_text_offset_bias), offset_correction, 2 })
local ability_cd_text_style   = create_text_style({ u * 55.8 + user_text_offset_bias, offset_correction, 2 }, "left")
local ability_buff_text_style = create_text_style({ u * 52.8 + user_text_offset_bias, u * 13.2, 2 }, "left",
    { 255, 0, 255, 0 }, "machine_medium", base_font_size * 1.5)
local stimm_timer_text_style  = create_text_style({ 2 * u, -(6 * u), 1 }, "left", { 255, 0, 255, 0 }, nil, nil,
    { 200 * u, 30 * u })
local ammo_reserve_text_style = create_text_style({ 0, 0, 2 })
local peril_text_style        = create_text_style({ 0, 0, 2 })
local ammo_clip_text_style    = create_text_style({ 0, 0, 1 }, "right", ARGB.GENERIC_WHITE)
local health_text_style       = create_text_style({ 0, 0, 1 }, "center", ARGB.GENERIC_WHITE)

local function create_node(position, node_size, h_align, v_align)
    return {
        parent               = "container",
        horizontal_alignment = h_align or "center",
        vertical_alignment   = v_align or "center",
        position             = position,
        size                 = node_size or size,
    }
end

local Definitions = {
    text_offset           = text_offset,
    offset_correction     = offset_correction,

    scenegraph_definition = {
        screen                         = UIWorkspaceSettings.screen,
        container                      = {
            parent               = "screen",
            vertical_alignment   = "center",
            horizontal_alignment = "center",
            size                 = size,
            position             = { settings_x, vertical_offset + settings_y, 0 },
        },

        peril_bar                      = create_node({ -(u * 6), -(u * 39.6), 1 }),
        dodge_bar                      = create_node({ u * 6, -(u * 40.6), 2 }),
        stamina_bar                    = create_node({ -(u * 6), -(u * 40.6), 3 }),
        charge_bar                     = create_node({ u * 6, -(u * 39.6), 4 }),

        ability_timer                  = create_node({ offset_correction + (text_offset * 2) - (u * 5), u * 1, 5 }, size,
            "left"),

        toughness_bar_corruption       = create_node({ u * 8, -(u * 61.6), 6 }, outer_size),
        toughness_bar_health           = create_node({ u * 8, -(u * 61.6), 5 }, outer_size),
        toughness_bar_damage           = create_node({ u * 8, -(u * 61.6), 5 }, outer_size),

        grenade_bar                    = create_node({ u * 5, -(u * 37.6), 7 }, inner_size),
        ammo_clip_bar                  = create_node({ -(u * 6), -(u * 42.6), 8 }, inner_size),
        talent_bar                     = create_node({ u * 6, -(u * 42.6), 8 }, inner_size),

        peril_text_display_node        = create_node(
            { -(offset_correction + text_offset + u * 105), u * 1 + offset_correction, 10 }, { u * 150, u * 30 }, "right"),
        ammo_reserve_text_display_node = create_node(
            { -(offset_correction + text_offset + u * 96), u * 14.2, 9 }, { u * 200, u * 30 }, "right",
            "top"),
        ammo_clip_text_display_node    = create_node(
            { -(offset_correction + text_offset + u * 117), -(offset_correction * 2.5) - (u * 8), 10 },
            { u * 150, u * 30 },
            "right"),

        stimm_indicator                = create_node(
            { offset_correction + text_offset + (u * 19), u * 22.2, 11 }, { u * 40, u * 15 }, "center",
            "top"),
        crate_indicator                = create_node(
            { offset_correction + text_offset - (u * 7), offset_correction + (u * 9), 12 }, { u * 15, u * 15 }, "center",
            "top"),
        health_text_display_node       = create_node({ 0, u * 55, 13 }, { u * 250, u * 30 }, "center"),
    },

    widget_definitions    = {
        ability_timer = create_widget_definition({
            { value_id = "ability_text", style_id = "ability_text", pass_type = "text", value = "", style = ability_buff_text_style },
        }, "ability_timer"),

        peril_text_display_widget = create_widget_definition({
            { value_id = "percent_text", style_id = "percent_text_style", pass_type = "text", value = "", style = peril_text_style },
        }, "peril_text_display_node"),

        ammo_reserve_display_widget = create_widget_definition({
            { value_id = "reserve_text_value", style_id = "reserve_text_style", pass_type = "text", value = "", style = ammo_reserve_text_style },
        }, "ammo_reserve_text_display_node"),

        ammo_clip_text_display_widget = create_widget_definition({
            { value_id = "ammo_clip_value_text", style_id = "ammo_clip_text_style", pass_type = "text", value = "", style = ammo_clip_text_style },
        }, "ammo_clip_text_display_node"),

        stimm_indicator_widget = create_widget_definition({
            { pass_type = "texture", value_id = "stimm_icon",       style_id = "stimm_icon",       style = { color = ARGB.GENERIC_WHITE, offset = { 0, 0, 0 }, visible = false, horizontal_alignment = "left", vertical_alignment = "center", size = { u * 15, u * 15 } } },
            { pass_type = "text",    value_id = "stimm_timer_text", style_id = "stimm_timer_text", value = "",                                                                                                                                                            size = { u * 200, u * 30 }, style = stimm_timer_text_style },
        }, "stimm_indicator"),

        crate_indicator_widget = create_widget_definition({
            { pass_type = "texture", value_id = "crate_icon", style_id = "crate_icon", style = { color = ARGB.GENERIC_WHITE, offset = { 0, 0, 0 }, visible = false } }
        }, "crate_indicator"),

        health_text_display_widget = create_widget_definition({
            { value_id = "health_text_value", style_id = "health_text_style", pass_type = "text", value = "", style = health_text_style },
        }, "health_text_display_node"),
    },
}

local feature_bindings = {
    { name = "stamina_feature" },
    { name = "charge_feature" },
    { name = "dodge_feature" },
    { name = "peril_feature" },
    { name = "toughness_hp_feature", args = { size = size, outer_size_factor = outer_size_factor } },
    { name = "ammo_clip_feature",    args = { size = size, inner_size_factor = inner_size_factor } },
    { name = "grenades_feature",     args = { size = size, inner_size_factor = inner_size_factor } },
}

local colors = { ARGB = ARGB, RGBA1 = RGBA1 }
local default_args = { size = size }

for i = 1, #feature_bindings do
    local binding = feature_bindings[i]
    local feature = mod:io_dofile("RingHud/scripts/mods/RingHud/features/" .. binding.name)
    if feature and feature.add_widgets then
        feature.add_widgets(Definitions.widget_definitions, nil, binding.args or default_args, colors)
    end
end

local TalentFeature = mod:io_dofile("RingHud/scripts/mods/RingHud/features/talent_feature")
if TalentFeature and TalentFeature.add_widgets then
    TalentFeature.add_widgets(
        Definitions.widget_definitions,
        nil,
        { size = size, inner_size_factor = inner_size_factor, scenegraph_id = "talent_bar" },
        colors
    )
end


-- Advanced ring placement. Every overlay sharing a scenegraph ring node moves together;
-- geometry changes are build-time only, avoiding per-frame allocations.
-- The text and pocketable entries (peril_text .. crate) have X/Y settings only: their ellipse
-- stays 1, set_player_ring_radius returns early for them, and their rotation stays 0.
local RING_NODES = {
    toughness = { "toughness_bar_corruption", "toughness_bar_health", "toughness_bar_damage" },
    peril = { "peril_bar" },
    stamina = { "stamina_bar" },
    charge = { "charge_bar" },
    dodge = { "dodge_bar" },
    blitz = { "grenade_bar" },
    talent = { "talent_bar" },
    ammo = { "ammo_clip_bar" },
    peril_text = { "peril_text_display_node" },
    reserve_text = { "ammo_reserve_text_display_node" },
    clip_text = { "ammo_clip_text_display_node" },
    health_text = { "health_text_display_node" },
    ability_text = { "ability_timer" },
    stimm = { "stimm_indicator" },
    crate = { "crate_indicator" },
}
local aspect_by_node = {}
for ring, nodes in pairs(RING_NODES) do
    local dx = tonumber(mod._settings and mod._settings["offset_" .. ring .. "_x"]) or 0
    local dy = tonumber(mod._settings and mod._settings["offset_" .. ring .. "_y"]) or 0
    local ellipse = tonumber(mod._settings and mod._settings["ellipse_" .. ring]) or 1
    for i = 1, #nodes do
        local node_id = nodes[i]
        local node = Definitions.scenegraph_definition[node_id]
        if node then
            node.position[1] = node.position[1] + dx * u
            node.position[2] = node.position[2] - dy * u
            if ellipse ~= 1 then aspect_by_node[node_id] = ellipse end
        end
    end
end
if next(aspect_by_node) then
    for _, widget in pairs(Definitions.widget_definitions) do
        local ellipse = aspect_by_node[widget.scenegraph_id]
        if ellipse and widget.style then
            for _, style in pairs(widget.style) do
                if style.material_values and style.material_values.arc_top_bottom and style.size then
                    style.size = { style.size[1], style.size[2] * ellipse }
                end
            end
        end
    end
end

-- Set each ring's individual radius through the existing shader uniform.
-- At saved defaults this writes precisely the original shader values.
for ring, nodes in pairs(RING_NODES) do
    local radius = mod._settings and mod._settings["radius_" .. ring]
    for _, widget in pairs(Definitions.widget_definitions) do
        for i = 1, #nodes do
            if widget.scenegraph_id == nodes[i] then
                mod.set_player_ring_radius(widget, ring, radius)
                break
            end
        end
    end
end

-- Apply saved rotation at construction. Rotating the texture rather than
-- changing arc_top_bottom keeps all live fill and segmented arc calculations.
for ring, nodes in pairs(RING_NODES) do
    local rotation = tonumber(mod._settings and mod._settings["rotation_" .. ring]) or 0
    if rotation ~= 0 then
        for _, widget in pairs(Definitions.widget_definitions) do
            for i = 1, #nodes do
                if widget.scenegraph_id == nodes[i] then
                    mod.set_player_ring_rotation(widget, rotation)
                    break
                end
            end
        end
    end
end

return Definitions
