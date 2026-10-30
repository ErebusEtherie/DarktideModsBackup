-- Advanced-editor preview sourced from RingHud's actual player and team widget definitions.
-- Only the displayed data are simulated. No live HUD state or widget material is shared.
local mod = get_mod("RingHud")
if not mod then return end
local Preview = {}
local REL = "RingHud/scripts/mods/RingHud/"
-- The text and pocketable entries (peril_text .. crate) have X/Y settings only. For them the
-- ellipse lookups fall back to 1, set_player_ring_radius returns early and rotation stays 0,
-- so the shared loops below only move their nodes.
-- Performance: editor-only; seven extra node moves per preview refresh, no HUD cost.
local RINGS = {
    { "toughness", "toughness_bar_corruption", "toughness_bar_health", "toughness_bar_damage" },
    { "peril", "peril_bar" },
    { "stamina", "stamina_bar" },
    { "charge", "charge_bar" },
    { "dodge", "dodge_bar" },
    { "blitz", "grenade_bar" },
    { "talent", "talent_bar" },
    { "ammo", "ammo_clip_bar" },
    { "peril_text", "peril_text_display_node" },
    { "reserve_text", "ammo_reserve_text_display_node" },
    { "clip_text", "ammo_clip_text_display_node" },
    { "health_text", "health_text_display_node" },
    { "ability_text", "ability_timer" },
    { "stimm", "stimm_indicator" },
    { "crate", "crate_indicator" },
}
local TEAM_KEYS = {
    "team_health", "team_tough", "team_ammo", "team_ability", "team_name",
    "team_classicon", "team_statusicon", "team_grenade", "team_crate", "team_stimm"
}
local STYLE_KEY = {
    health_value_text_style = 1, toughness_text_style = 2,
    reserve_text_style = 3, ability_cd_text_style = 4,
    name_text_style = 5, arch_icon = 6, status_icon = 7,
    throwable_icon = 8, crate_icon = 9, stimm_icon = 10,
}
local U = mod:io_dofile(REL .. "systems/utils")
local DODGE_ARCS = U.get_segment_arcs({}, 4, 0.51, 0.995, 0.03)
local GRENADE_ARCS = U.get_segment_arcs({}, 3, -0.255, 0.235, 0.025)
-- Match the arc envelope and health/damage separator used by
-- features/toughness_hp_feature.lua. Its widget definitions initialise every
-- toughness arc to {0, 0}; the live update expands them at runtime.
local TOUGH_ARC_MIN = -0.150
local TOUGH_ARC_MAX = 0.160
local TOUGH_HP_GAP = 0.025
local PREVIEW_TOUGHNESS_FRACTION = 0.72
local PLAYER_SAMPLE = {
    health_text_display_widget = { health_text_value = "158" },
    peril_text_display_widget = { percent_text = "53%" },
    ammo_reserve_display_widget = { reserve_text_value = "92" },
    ammo_clip_text_display_widget = { ammo_clip_value_text = "18" },
    ability_timer = { ability_text = "12" },
    -- Real game pocketable icons (hud_icon_small from the power stimm and medical crate weapon
    -- templates), so the stimm and crate entries are visible while they are positioned.
    -- Performance: two content strings at editor-file load only; no HUD cost.
    stimm_indicator_widget = { stimm_icon = "content/ui/materials/icons/pocketables/hud/small/party_syringe_power" },
    crate_indicator_widget = { crate_icon = "content/ui/materials/icons/pocketables/hud/small/party_medic_crate" },
}
-- Two separate sample teammates fit at the *actual* tile scale.  They deliberately
-- have different health/corruption values, so the real segmented presentation is
-- visible instead of a hand-drawn/full-health approximation.
local TEAM_SAMPLES = {
    { name = "VARLET", archetype = "veteran", slot = 2,
      wounds = 3, hp = 0.74, corruption = 0.0, health = 148, toughness = 92,
      reserve = 0.61, ability = 12 },
    { name = "PENITENT", archetype = "zealot", slot = 3,
      wounds = 3, hp = 0.41, corruption = 0.18, health = 82, toughness = 38,
      reserve = 0.33, ability = 7 },
}
local PLAYER_STAGE = "rh_actual_player_stage"
local TEAM_STAGE = "rh_actual_team_stage"
local PLAYER_DEFINITIONS = nil
local C = mod:io_dofile(REL .. "systems/constants")
local Health = mod:io_dofile(REL .. "team/team_health")
local Toughness = mod:io_dofile(REL .. "team/team_toughness")
local UISettings = require("scripts/settings/ui/ui_settings")
local baseline = { player = {}, player_styles = {}, team = {} }
local team_widget_slots = {}
local function copy(t) return table.clone(t) end

local function attach_widget(widget_defs, name, definition, node_id)
    local d = copy(definition)
    d.scenegraph_id = node_id
    widget_defs[name] = d
    return d
end

local function team_sample_name(sample, floating)
    local mode = (mod._settings and mod._settings.team_name_icon) or "name0_icon1_status1"
    if floating and mode:find("name0", 1, true) then return "" end
    local prefix = ""
    if mode:find("icon0", 1, true) then
        local glyph = mod.get_archetype_glyph({ archetype = { name = sample.archetype } })
        if glyph ~= "" then prefix = "{#font(machine_medium)}" .. glyph .. " " end
    end
    local tint = UISettings.player_slot_colors and UISettings.player_slot_colors[sample.slot]
    if tint then
        return string.format("{#color(%d,%d,%d)}%s%s{#reset()}",
            tint[2] or 255, tint[3] or 255, tint[4] or 255,
            prefix, sample.name)
    end
    return prefix .. sample.name
end

local function team_defaults(definition, slot, floating)
    local sample = TEAM_SAMPLES[slot]
    local content = definition.content
    local style = definition.style
    local mode = (mod._settings and mod._settings.team_name_icon) or "name0_icon1_status1"
    local name = team_sample_name(sample, floating)
    content.name_text_value = name
    content.header_text = name
    content.arch_icon = mod.get_archetype_glyph({ archetype = { name = sample.archetype } })
    content.status_icon = nil

    -- Same renderer-independent calculation as team/markers/apply.lua uses in
    -- game.  It updates the actual health/corruption passes, not mock arcs.
    if style.hp_seg_1 then
        local tint = UISettings.player_slot_colors and UISettings.player_slot_colors[sample.slot]
            or mod.PALETTE_ARGB255.GENERIC_WHITE
        Health.update(style, tint, sample.wounds, sample.hp, sample.corruption, nil)
        local hp_mode = (mod._settings and mod._settings.team_hp_bar) or "team_hp_bar_context_text_off"
        local show_bar = hp_mode ~= "team_hp_disabled"
        for i = 1, C.MAX_HP_SEGMENTS do
            local hp_key = "hp_seg_" .. i
            content[hp_key .. "_visible"] = show_bar and style[hp_key] and style[hp_key].visible == true or false
            if i <= C.MAX_WOUNDS_CAP then
                local co_key = "cor_seg_" .. i
                content[co_key .. "_visible"] = show_bar and style[co_key] and style[co_key].visible == true or false
            end
        end
        -- Use the actual archetype font glyph rather than the placeholder "V".
        if style.arch_icon then
            style.arch_icon.visible = mode:find("icon0", 1, true) == nil
            if style.arch_icon.text_color then
                local tc = style.arch_icon.text_color
                tc[1], tc[2], tc[3], tc[4] = tint[1], tint[2], tint[3], tint[4]
            end
        end
        Toughness.update_text({ style = style, content = content }, sample.toughness, nil)
        content.health_value_text = tostring(sample.health)
        local show_hp_text = hp_mode:find("text_context", 1, true) ~= nil
            or hp_mode:find("text_always", 1, true) ~= nil
        if style.health_value_text_style then style.health_value_text_style.visible = show_hp_text end
        if style.toughness_text_style then style.toughness_text_style.visible = show_hp_text end
        local team_munitions = (mod._settings and mod._settings.team_munitions)
            or "team_munitions_ammo_context_cd_enabled"
        local disabled = team_munitions == "team_munitions_disabled"
        content.reserve_text_value = string.format("%.0f%%", sample.reserve * 100)
        if style.reserve_text_style then
            style.reserve_text_style.visible = not disabled
            local ammo_colors = mod.PALETTE_ARGB255
            local col = sample.reserve >= 0.85 and ammo_colors.AMMO_TEXT_COLOR_HIGH
                or sample.reserve >= 0.65 and ammo_colors.AMMO_TEXT_COLOR_MEDIUM_H
                or sample.reserve >= 0.45 and ammo_colors.AMMO_TEXT_COLOR_MEDIUM_L
                or sample.reserve >= 0.25 and ammo_colors.AMMO_TEXT_COLOR_LOW
                or ammo_colors.AMMO_TEXT_COLOR_CRITICAL
            local c = style.reserve_text_style.text_color
            if c and col then c[1],c[2],c[3],c[4] = col[1],col[2],col[3],col[4] end
        end
        content.ability_cd_text = tostring(sample.ability) .. "s"
        if style.ability_cd_text_style then
            style.ability_cd_text_style.visible = not disabled
                and team_munitions ~= "team_munitions_ammo_context_cd_disabled"
        end
        -- No faux icons: real pocketable and blitz icons depend on the equipped
        -- item.  The preview never renders replacement letters or squares.
        content.throwable_icon, content.crate_icon, content.stimm_icon = nil, nil, nil
        if style.throwable_icon then style.throwable_icon.visible = false end
        if style.crate_icon then style.crate_icon.visible = false end
        if style.stimm_icon then style.stimm_icon.visible = false end
    end
end

local function player_defaults(name, definition)
    local sample = PLAYER_SAMPLE[name]
    if sample then
        for k, v in pairs(sample) do definition.content[k] = v end
    end
    local is_toughness_health = name == "toughness_bar_health"
    local is_toughness_other = name == "toughness_bar_corruption" or name == "toughness_bar_damage"
    -- At full health with no corruption, the real bar's health envelope runs
    -- from TOUGH_ARC_MIN to TOUGH_ARC_MAX minus half the health/damage gap.
    -- Use the same notch splitter as gameplay to show a partial toughness fill
    -- *without shortening the unfilled outline*.
    local toughness_split
    if is_toughness_health then
        local hp_top = TOUGH_ARC_MAX - TOUGH_HP_GAP * 0.5
        local fill_point = TOUGH_ARC_MIN + (TOUGH_ARC_MAX - TOUGH_ARC_MIN) * PREVIEW_TOUGHNESS_FRACTION
        local hp_fill = math.clamp((fill_point - TOUGH_ARC_MIN) / (hp_top - TOUGH_ARC_MIN), 0, 1)
        toughness_split = mod.notch_split(hp_top, TOUGH_ARC_MIN, hp_fill)
    end
    local is_dodge = name == "dodge_bar"
    local is_grenade = name == "grenade_bar"
    local is_ammo = name == "ammo_clip_bar"
    local is_charge = name == "charge_bar"
    local is_talent = name == "talent_bar"
    local is_peril = name == "peril_bar"
    local peril_spectrum = mod.PALETTE_RGBA1 and mod.PALETTE_RGBA1.peril_color_spectrum
    local peril_color = peril_spectrum and peril_spectrum[math.max(1, math.ceil(#peril_spectrum * 0.53))]
    for id, style in pairs(definition.style or {}) do
        -- Fake gameplay values do not run the ordinary text update functions.
        -- Supply the corresponding *explicit* in-game text tints, rather than
        -- accidentally displaying constructor placeholder colours in the editor.
        if name == "ability_timer" and id == "ability_text" then
            U.set_style_text_color(style, mod.PALETTE_ARGB255.GENERIC_WHITE)
        elseif name == "health_text_display_widget" and id == "health_text_style" then
            U.set_style_text_color(style, mod.PALETTE_ARGB255.GENERIC_WHITE)
        elseif name == "stimm_indicator_widget" and id == "stimm_icon" then
            -- Same tint pocketable_feature.lua gives a power stimm. set_style_color copies the
            -- values into this preview copy's own colour table, never into the palette.
            style.visible = true
            U.set_style_color(style, mod.PALETTE_ARGB255.POWER_RED)
        elseif name == "crate_indicator_widget" and id == "crate_icon" then
            -- Same tint pocketable_feature.lua gives a medical crate, including the user's colour choice.
            local key = mod._settings and mod._settings.medical_crate_color
            style.visible = true
            U.set_style_color(style, (key and mod.PALETTE_ARGB255[key]) or mod.PALETTE_ARGB255.HEALTH_GREEN)
        end
        local mv = style.material_values
        if mv and mv.arc_top_bottom then
            -- Same passes and same materials as the real player HUD. Set *only*
            -- a representative progress value and visibility on these preview copies.
            local is_overlay = string.find(id, "corruption", 1, true)
                or string.find(id, "damage", 1, true)
                or string.find(id, "edge", 1, true)
            local visible = not is_overlay
            local amount = 1
            if is_toughness_health then
                -- These are the actual health_segment / health_segment_edge
                -- passes. Their default arcs are {0, 0}, which made the
                -- earlier preview show a tiny/absent toughness bar.
                local part
                if id == "health_segment" then
                    part = toughness_split.base
                    amount = 1
                elseif id == "health_segment_edge" then
                    part = toughness_split.edge
                    amount = 0
                end
                visible = part ~= nil and part.show
                if part then
                    mv.arc_top_bottom[1], mv.arc_top_bottom[2] = part.top, part.bottom
                end
            elseif is_toughness_other then
                -- No damaged or corrupted health in this sample; gameplay
                -- hides these two arc layers in the same situation.
                visible, amount = false, 0
            elseif is_dodge then
                local i = tonumber(string.match(id, "^dodge_bar_(%d+)$"))
                visible = i ~= nil and i <= 4
                if visible then
                    local a = DODGE_ARCS[i]
                    mv.arc_top_bottom[1], mv.arc_top_bottom[2] = a[1], a[2]
                    amount = i <= 3 and 1 or 0
                end
            elseif is_grenade then
                local i = tonumber(string.match(id, "^grenade_segment_(%d+)$"))
                visible = i ~= nil and i <= 3
                if visible then
                    local a = GRENADE_ARCS[i]
                    mv.arc_top_bottom[1], mv.arc_top_bottom[2] = a[1], a[2]
                    amount = i <= 2 and 1 or 0
                end
            elseif is_charge then
                visible = id == "charge_bar_1" or id == "charge_bar_2"
            elseif is_talent then
                visible = id == "talent_bar"
            elseif is_ammo then
                visible = id == "ammo_clip_unfilled_background"
                    or id == "ammo_clip_filled_single"
                if id == "ammo_clip_filled_single" then
                    mv.arc_top_bottom[1] = 0.49 + (0.98 - 0.49) * 0.65
                end
            elseif is_peril then
                visible = id == "peril_bar"
                -- Peril's own envelope (PERIL_ARC_BOTTOM 0.01 .. PERIL_ARC_TOP 0.495 in
                -- features/peril_feature.lua), filled to the sample 53%.
                -- Performance: one arc value at editor-file load only; no HUD cost.
                mv.arc_top_bottom[1] = 0.01 + (0.495 - 0.01) * 0.53
                if peril_color then mv.outline_color = table.clone(peril_color) end
            end
            style.visible = visible and true or false
            mv.amount = amount
        elseif style.font_size then
            style.visible = true
        end
    end
end

local function map_player(scene, widgets)
    local unit_before = mod.scalable_unit
    local src = mod:io_dofile(REL .. "core/RingHud_definitions_player")
    local unit = mod.scalable_unit or 1
    if unit_before ~= nil then mod.scalable_unit = unit_before end
    PLAYER_DEFINITIONS = src
    scene[PLAYER_STAGE] = {
        parent = "root", horizontal_alignment = "center", vertical_alignment = "center",
        position = { -275, 42, 2 }, size = { 240 * unit, 240 * unit },
    }
    for id, node in pairs(src.scenegraph_definition) do
        if id ~= "screen" then
            local dest_id = "rh_real_player_" .. id
            local c = copy(node)
            c.parent = id == "container" and PLAYER_STAGE or "rh_real_player_" .. node.parent
            if id == "container" then
                -- The real player HUD has a screen-centred anchor; the preview has
                -- the same anchor in a smaller dedicated stage, preserving geometry.
                c.position = { 0, (node.position[2] or 0) - ((mod._settings and mod._settings.player_hud_offset_y) or 0), 0 }
            end
            scene[dest_id] = c
        end
    end
    for name, def in pairs(src.widget_definitions) do
        local id = "rh_real_player_widget_" .. name
        local new_def = attach_widget(widgets, id, def, "rh_real_player_" .. def.scenegraph_id)
        player_defaults(name, new_def)
        baseline.player_styles[name] = {}
        for style_name, st in pairs(new_def.style or {}) do
            if st.size then
                local category
                for i = 1, #RINGS do
                    for j = 2, #RINGS[i] do
                        if def.scenegraph_id == RINGS[i][j] then category = RINGS[i][1]; break end
                    end
                    if category then break end
                end
                local starting_ellipse = category and tonumber(mod._settings["ellipse_" .. category]) or 1
                baseline.player_styles[name][style_name] = st.size[2] / (starting_ellipse and starting_ellipse ~= 0 and starting_ellipse or 1)
            end
        end
    end
    for i = 1, #RINGS do
        local ring = RINGS[i]
        local key = ring[1]
        baseline.player[key] = {}
        local initial_x = (tonumber(mod._settings["offset_" .. key .. "_x"]) or 0) * unit
        local initial_y = (tonumber(mod._settings["offset_" .. key .. "_y"]) or 0) * unit
        for j = 2, #ring do
            local id = "rh_real_player_" .. ring[j]
            if scene[id] then
                baseline.player[key][id] = {
                    scene[id].position[1] - initial_x,
                    scene[id].position[2] + initial_y,
                }
            end
        end
    end
    Preview.player_unit = unit
end

local function map_team(scene, widgets)
    scene[TEAM_STAGE] = {
        parent = "root", horizontal_alignment = "center", vertical_alignment = "center",
        position = { -270, 45, 2 }, size = { 480, 460 },
    }
    local Docked = mod:io_dofile(REL .. "core/RingHud_definitions_team_docked")
    local Floating = mod:io_dofile(REL .. "core/RingHud_definitions_team_nameplate")
    local docked = Docked.build_definitions()
    -- The preview area cannot contain three full-size rings side by side. Show
    -- two correctly sized/positioned tiles rather than three overlapping tiles.
    for i = 1, 2 do
        local g = "rh_team_" .. i .. "_group"
        local t = "rh_team_" .. i .. "_tile_node"
        local n = "rh_team_" .. i .. "_name_node"
        scene["rh_real_docked_" .. g] = {
            parent = TEAM_STAGE, horizontal_alignment = "center", vertical_alignment = "center",
            size = copy(docked.scenegraph_definition[g].size),
            position = { 0, (i == 1 and 110 or -110), i },
        }
        for _, id in pairs({ t, n }) do
            local nd = copy(docked.scenegraph_definition[id])
            nd.parent = "rh_real_docked_" .. g
            scene["rh_real_docked_" .. id] = nd
        end
        for _, kind in pairs({ "tile", "name" }) do
            local name = "rh_team_" .. kind .. "_" .. i
            local id = "rh_real_docked_widget_" .. name
            local def = attach_widget(widgets, id, docked.widget_definitions[name],
                "rh_real_docked_" .. docked.widget_definitions[name].scenegraph_id)
            team_defaults(def, i, false)
            team_widget_slots[id] = i
        end
    end
    for i = 1, 2 do
        local node = "rh_real_floating_node_" .. i
        scene[node] = {
            parent = TEAM_STAGE, horizontal_alignment = "center", vertical_alignment = "center",
            size = copy(C.MARKER_SIZE_BASE),
            position = { (i == 1 and -118 or 118), 0, i },
        }
        local id = "rh_real_floating_widget_" .. i
        -- Live marker widgets are built with scale 1.0. A hardcoded 0.72
        -- made the old preview much smaller than the HUD's actual tiles.
        -- Copy before team_defaults mutates it: the raw definition's styles reference
        -- mod.PALETTE_ARGB255 entries (e.g. GENERIC_WHITE), which would otherwise be
        -- overwritten with a sample teammate's slot tint for the whole mod.
        -- Performance: one deep table clone per preview tile (2 total) at editor-file
        -- load only; no per-frame cost.
        local def = copy(Floating.build_marker_definitions(1.0, node))
        widgets[id] = def
        -- Apply the same non-ring offset compensation as the live marker
        -- template (separate from the per-component geometry settings).
        local team_scale = (mod._settings and mod._settings.team_tiles_scale) or 1
        if team_scale ~= 1 then
            for _, st in pairs(def.style or {}) do
                if st.offset and not (st.material_values and st.material_values.SizeThicknessOutline) then
                    st.offset[1] = st.offset[1] / team_scale
                    st.offset[2] = st.offset[2] / team_scale
                end
            end
        end
        team_defaults(def, i, true)
        team_widget_slots[id] = i
    end

    -- Cache the *unmodified* starting positions, taking account of the real
    -- team_layout.apply() scaling/edge-alignment compensation. This ensures
    -- that returning to X=Y=0, scale=1 reproduces the actual tile definition.
    local unit = (C.TILE_SIZE or 240) / 240
    local team_scale = (mod._settings and mod._settings.team_tiles_scale) or 1
    for id in pairs(team_widget_slots) do
        local def = widgets[id]
        baseline.team[id] = {}
        for style_name, st in pairs(def.style or {}) do
            local ix = STYLE_KEY[style_name]
            if ix then
                local suffix = id:find("rh_real_docked_", 1, true) == 1 and "_docked" or ""
                local key = TEAM_KEYS[ix]
                local x = tonumber(mod._settings[key .. suffix .. "_off_x"]) or 0
                local y = tonumber(mod._settings[key .. suffix .. "_off_y"]) or 0
                local scale = tonumber(mod._settings[key .. suffix .. "_scale"]) or 1
                if scale <= 0 then scale = 1 end
                local bw = st.size and st.size[1] / (st.font_size and 1 or scale)
                local bh = st.size and st.size[2] / (st.font_size and 1 or scale)
                local cx = bw and st.horizontal_alignment ~= "center"
                    and (st.horizontal_alignment == "right" and 1 or -1) * bw * (scale - 1) * 0.5 or 0
                local cy = bh and st.vertical_alignment ~= "center"
                    and (st.vertical_alignment == "bottom" and 1 or -1) * bh * (scale - 1) * 0.5 or 0
                local off = st.offset or { 0, 0, 0 }
                -- Floating marker creation divides non-bar offsets by the
                -- global tile scale *after* applying component adjustments.
                local factor = suffix == "" and 1 / team_scale or 1
                baseline.team[id][style_name] = {
                    off[1] - (x * unit + cx) * factor,
                    off[2] - (-y * unit + cy) * factor,
                    st.font_size and st.font_size / scale or nil,
                    bw, bh,
                }
            end
        end
    end
end

function Preview.install(scene, widgets)
    map_player(scene, widgets)
    map_team(scene, widgets)
end

function Preview.refresh(widgets, scenegraph, page, index, assets_ready)
    local settings = mod._settings
    local player = page == 1
    local floating = page == 2
    for id, widget in pairs(widgets) do
        if string.find(id, "^rh_real_player_widget_") then
            widget.visible = player and assets_ready
            if player then
                local name = string.sub(id, #"rh_real_player_widget_" + 1)
                local def = PLAYER_DEFINITIONS.widget_definitions[name]
                local key
                for i = 1, #RINGS do
                    for j = 2, #RINGS[i] do
                        if def.scenegraph_id == RINGS[i][j] then key = RINGS[i][1]; break end
                    end
                    if key then break end
                end
                if key then
                    local aspect = tonumber(settings["ellipse_" .. key]) or 1
                    for style_name, st in pairs(widget.style or {}) do
                        local original_h = baseline.player_styles[name][style_name]
                        if original_h and st.size then st.size[2] = original_h * aspect end
                    end
                    mod.set_player_ring_radius(widget, key, settings["radius_" .. key])
                    mod.set_player_ring_rotation(widget, tonumber(settings["rotation_" .. key]) or 0)
                end
                widget.dirty = true
            end
        elseif string.find(id, "^rh_real_floating_widget_") or string.find(id, "^rh_real_docked_widget_") then
            local active = (floating and string.find(id, "^rh_real_floating_widget_"))
                or (page == 3 and string.find(id, "^rh_real_docked_widget_"))
            widget.visible = active and assets_ready and true or false
            if active then
                team_defaults(widget, team_widget_slots[id], floating)
                local suffix = floating and "" or "_docked"
                local unit = (C.TILE_SIZE or 240) / 240
                local team_scale = (settings.team_tiles_scale or 1)
                local factor = floating and 1 / team_scale or 1
                for style_name, saved in pairs(baseline.team[id]) do
                    local ix = STYLE_KEY[style_name]
                    local key = TEAM_KEYS[ix]
                    local dx = tonumber(settings[key .. suffix .. "_off_x"]) or 0
                    local dy = tonumber(settings[key .. suffix .. "_off_y"]) or 0
                    local scale = tonumber(settings[key .. suffix .. "_scale"]) or 1
                    if scale <= 0 then scale = 1 end
                    local st = widget.style[style_name]
                    if st then
                        if not st.offset then st.offset = { 0, 0, 0 } end
                        local cx, cy = 0, 0
                        if not saved[3] and scale ~= 1 then
                            if saved[4] and st.horizontal_alignment ~= "center" then
                                cx = (st.horizontal_alignment == "right" and 1 or -1)
                                    * saved[4] * (scale - 1) * 0.5
                            end
                            if saved[5] and st.vertical_alignment ~= "center" then
                                cy = (st.vertical_alignment == "bottom" and 1 or -1)
                                    * saved[5] * (scale - 1) * 0.5
                            end
                        end
                        st.offset[1] = saved[1] + (dx * unit + cx) * factor
                        st.offset[2] = saved[2] + (-dy * unit + cy) * factor
                        if saved[3] then st.font_size = saved[3] * scale end
                        if saved[4] and saved[5] and st.size and not saved[3] then
                            st.size[1], st.size[2] = saved[4] * scale, saved[5] * scale
                        end
                    end
                end
                widget.dirty = true
            end
        end
    end
    if page == 3 then
        local horizontal = settings.team_docked_axis == "horizontal"
        for i = 1, 2 do
            local nd = scenegraph["rh_real_docked_rh_team_" .. i .. "_group"]
            if nd then
                nd.position[1] = horizontal and (i == 1 and 118 or -118) or 0
                nd.position[2] = horizontal and 0 or (i == 1 and 110 or -110)
            end
        end
    end
    if player then
        local u = Preview.player_unit or 1
        for i = 1, #RINGS do
            local ring = RINGS[i]
            local dx = (tonumber(settings["offset_" .. ring[1] .. "_x"]) or 0) * u
            local dy = (tonumber(settings["offset_" .. ring[1] .. "_y"]) or 0) * u
            for id, xy in pairs(baseline.player[ring[1]]) do
                local nd = scenegraph[id]
                if nd then nd.position[1], nd.position[2] = xy[1] + dx, xy[2] - dy end
            end
        end
    end
end

mod.advanced_preview = Preview
return Preview
