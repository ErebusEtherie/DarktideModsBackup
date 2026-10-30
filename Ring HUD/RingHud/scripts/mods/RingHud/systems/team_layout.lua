-- Advanced per-component teammate layout, build-time only.
local mod = get_mod("RingHud"); if not mod then return {} end
local C = mod:io_dofile("RingHud/scripts/mods/RingHud/systems/constants")
mod.team_layout = mod.team_layout or {}
mod.team_layout.KEYS = { "team_health", "team_tough", "team_ammo", "team_ability", "team_name", "team_classicon", "team_statusicon", "team_grenade", "team_crate", "team_stimm" }
mod.team_layout.STYLE_KEYS = {
    health_value_text_style = "team_health", toughness_text_style = "team_tough",
    reserve_text_style = "team_ammo", ability_cd_text_style = "team_ability",
    name_text_style = "team_name", arch_icon = "team_classicon",
    status_icon = "team_statusicon", throwable_icon = "team_grenade",
    crate_icon = "team_crate", stimm_icon = "team_stimm",
}
function mod.team_layout.ids(key, layout)
    local suffix = layout == "docked" and "_docked" or ""
    return key .. suffix .. "_off_x", key .. suffix .. "_off_y", key .. suffix .. "_scale"
end
function mod.team_layout.apply(style, style_id, layout)
    local key = mod.team_layout.STYLE_KEYS[style_id]
    if not style or not key then return end
    local x_id, y_id, scale_id = mod.team_layout.ids(key, layout)
    local settings = mod._settings or {}
    local dx, dy = tonumber(settings[x_id]) or 0, tonumber(settings[y_id]) or 0
    local sc = tonumber(settings[scale_id]) or 1
    -- Zero offsets and unit scale must be an exact no-op: leave vanilla/original
    -- RingHud style tables untouched, including absent offset fields.
    if dx == 0 and dy == 0 and sc == 1 then return end
    local unit = (C.TILE_SIZE or 240) / 240
    local o = style.offset
    if not o then
        o = { 0, 0, 0 }
        style.offset = o
    end
    o[1] = (o[1] or 0) + dx * unit
    o[2] = (o[2] or 0) - dy * unit
    if sc <= 0 or sc == 1 then return end
    if type(style.font_size) == "number" then
        style.font_size = style.font_size * sc
    elseif style.size then
        local w, h = style.size[1] or 0, style.size[2] or 0
        style.size[1], style.size[2] = w * sc, h * sc
        -- Preserve visual centre for non-centre-aligned icon quads.
        local xalign, yalign = style.horizontal_alignment, style.vertical_alignment
        if xalign ~= "center" then o[1] = o[1] + (xalign == "right" and 1 or -1) * w * (sc - 1) * 0.5 end
        if yalign ~= "center" then o[2] = o[2] + (yalign == "bottom" and 1 or -1) * h * (sc - 1) * 0.5 end
    end
end
function mod.team_layout.apply_all(style_map, layout)
    if not style_map then return end
    for id, style in pairs(style_map) do mod.team_layout.apply(style, id, layout) end
end
return mod.team_layout
