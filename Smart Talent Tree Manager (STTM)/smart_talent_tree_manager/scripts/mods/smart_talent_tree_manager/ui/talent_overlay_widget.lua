local TalentOverlayWidget = {}
local mod = get_mod("smart_talent_tree_manager")
local dlog = mod:io_dofile("smart_talent_tree_manager/scripts/mods/smart_talent_tree_manager/utils/debug_file_log") or { write = function() end }
local StatModel = mod:io_dofile("smart_talent_tree_manager/scripts/mods/smart_talent_tree_manager/core/stat_model")

local MAX_LINES = 120
local PANEL_W = 760
local PADDING = 12
local LINE_H = 26
local SMALL_LINE_H = 22
local HEADER_H = 34
local SEP_H = 3
local GAP = 6
local MAX_SYN_HOT = 12
local MAX_SYN_ICONS = 8
local MAX_STAT_HOT = 0
local PATCH_LIST_MAX = 12

local COLORS = {
    background   = { 200, 12, 12, 12 },
    border       = { 180, 70, 70, 90 },
    header       = { 255, 200, 170, 90 },
    subheader    = { 220, 180, 170, 170 },
    light_text   = { 255, 230, 230, 230 },
    offensive    = { 255, 200, 130, 130 },
    defensive    = { 255, 130, 190, 220 },
    ability      = { 255, 190, 150, 220 },
    utility      = { 255, 160, 220, 160 },
    positive     = { 255, 150, 220, 120 },
    negative     = { 255, 220, 120, 120 },
    neutral      = { 255, 180, 180, 180 },
    synergy      = { 255, 255, 230, 70 },
    synergy_selected = { 255, 255, 250, 160 },
    warning      = { 255, 220, 170, 120 },
    search       = { 255, 170, 190, 220 },
    value        = { 255, 255, 230, 150 },
    source_name  = { 255, 160, 180, 200 },
    hidden       = { 0, 0, 0, 0 },
}

-- Per-characteristic colors for the synergy LABEL (rule 8: the characteristic
-- word keeps its own color, the rest of the line stays yellow). Deliberately
-- bright/legible and NEVER the purple "vomit" palette from STAT_COLORS.
local SYN_STAT_COLORS = {
    toughness_damage_reduction = { 255, 120, 200, 255 },  -- bright pink (DR)
    damage_reduction          = { 255, 120, 200, 255 },
    toughness                 = { 255, 120, 220, 255 },
    max_toughness             = { 255, 120, 220, 255 },
    max_health                = { 255, 120, 160, 160 },
    health                    = { 255, 120, 160, 160 },
    damage                    = { 255, 150, 255, 120 },  -- green (damage)
    crit_chance               = { 255, 255, 200, 110 },  -- orange (crit)
    crit_damage               = { 255, 255, 170, 90 },
    power                     = { 255, 255, 220, 120 },
    attack_speed              = { 255, 200, 255, 150 },
    weakspot_damage           = { 255, 180, 255, 140 },
    rending                   = { 255, 200, 230, 150 },
    movement_speed            = { 255, 150, 220, 255 },
    stamina                   = { 255, 160, 210, 255 },
    cooldown_reduction        = { 255, 170, 200, 255 },
}

local STAT_COLORS = {
    toughness             = { 255, 64, 224, 208 },
    toughness_regen       = { 255, 64, 224, 208 },
    toughness_regen_rate  = { 255, 64, 224, 208 },
    toughness_regen_modifier = { 255, 64, 224, 208 },
    toughness_regen_rate_modifier = { 255, 64, 224, 208 },
    toughness_regen_rate_multiplier = { 255, 64, 224, 208 },
    toughness_regen_delay = { 255, 64, 224, 208 },
    toughness_extra_regen_rate = { 255, 64, 224, 208 },
    toughness_regeneration= { 255, 64, 224, 208 },
    toughness_replenish   = { 255, 64, 224, 208 },
    toughness_replenishment= { 255, 64, 224, 208 },
    toughness_melee_replenish = { 255, 64, 224, 208 },
    toughness_replenish_multiplier = { 255, 64, 224, 208 },
    toughness_coherency   = { 255, 150, 220, 220 },
    toughness_damage_reduction = { 255, 100, 200, 220 },
    toughness_damage_taken_modifier = { 255, 100, 200, 220 },
    toughness_damage_taken_multiplier = { 255, 100, 200, 220 },
    melee_toughness_damage_taken_modifier = { 255, 100, 200, 220 },
    ranged_toughness_damage_taken_modifier = { 255, 100, 200, 220 },
    max_toughness         = { 255, 64, 224, 208 },
    max_toughness_modifier = { 255, 64, 224, 208 },
    stamina               = { 255, 255, 224, 189 },
    health                = { 255, 255, 200, 200 },
    max_health            = { 255, 255, 200, 200 },
    max_health_modifier   = { 255, 255, 200, 200 },
    damage                = { 255, 255, 165, 0 },
    damage_taken          = { 255, 100, 200, 220 },
    damage_taken_modifier = { 255, 100, 200, 220 },
    damage_taken_multiplier = { 255, 100, 200, 220 },
    damage_reduction      = { 255, 100, 200, 220 },
    corruption            = { 255, 180, 120, 220 },
    corruption_damage_taken_modifier = { 255, 180, 120, 220 },
    toxic                 = { 255, 180, 120, 220 },
    gas                   = { 255, 180, 120, 220 },
    power                 = { 255, 255, 165, 0 },
    power_modifier        = { 255, 255, 165, 0 },
    power_level_modifier  = { 255, 255, 165, 0 },
    crit                  = { 255, 220, 60, 60 },
    crit_chance           = { 255, 220, 60, 60 },
    crit_damage           = { 255, 220, 60, 60 },
    critical_strike       = { 255, 220, 60, 60 },
    peril                 = { 255, 200, 160, 255 },
    warp                  = { 255, 200, 160, 255 },
    attack_speed          = { 255, 144, 238, 144 },
    movement_speed        = { 255, 120, 200, 120 },
    speed                 = { 255, 120, 200, 120 },
    coherency             = { 255, 150, 220, 220 },
    cooldown              = { 255, 170, 170, 255 },
    resistance            = { 255, 200, 200, 160 },
    reduction             = { 255, 100, 200, 220 },
    bleed                 = { 255, 200, 80, 80 },
    burn                  = { 255, 255, 140, 40 },
    ammo                  = { 255, 180, 180, 100 },
    reload                = { 255, 180, 180, 100 },
    clip                  = { 255, 180, 180, 100 },
    dodge                 = { 255, 100, 200, 180 },
    stagger               = { 255, 180, 140, 100 },
    impact                = { 255, 180, 140, 100 },
    cleave                = { 255, 235, 90, 160 },
    block                 = { 255, 100, 200, 220 },
    suppression           = { 255, 160, 160, 180 },
    rending               = { 255, 220, 120, 220 },
    electrocute           = { 255, 130, 180, 200 },
    electrocuted          = { 255, 130, 180, 200 },
    electrocutes          = { 255, 130, 180, 200 },
    max_health_damage_taken_per_hit = { 255, 180, 140, 100 },
    wounds                = { 255, 255, 180, 180 },
    armor                 = { 255, 190, 190, 210 },
    unyielding            = { 255, 255, 165, 0 },
    carapace              = { 255, 190, 190, 210 },
    flak                  = { 255, 190, 190, 210 },
    maniac                = { 255, 190, 190, 210 },
    specialist            = { 255, 255, 140, 40 },
    elite                 = { 255, 220, 60, 60 },
    weakspot              = { 255, 220, 60, 60 },
    grenade               = { 255, 255, 140, 40 },
    health_on_kill        = { 255, 255, 200, 200 },
}

-- ═══════════════════════════════════════════════════════════════════════════
-- DESCRIPTION STAT-COLOR SCHEME
-- ═══════════════════════════════════════════════════════════════════════════
-- Resolve stat/parameter highlight colors from the common description palette
-- (game `Color` names, defaults from Enhanced_descriptions_data.lua)
-- so the panel matches other description UIs exactly (coherency =
-- citadel_kindleflame pink-flesh, toughness = ui_difficulty_1, damage =
-- citadel_jokaero_orange, ...). When a matching description UI mod is
-- installed we also honor its color settings. Falls back to the local
-- STAT_COLORS/SYN_STAT_COLORS palettes when a color is unavailable.
local ED_COLOR_NAMES = {
    toughness      = "ui_difficulty_1",
    coherency      = "citadel_kindleflame",
    damage         = "citadel_jokaero_orange",
    cleave         = "player_slot_2_bright",
    crit           = "citadel_yriel_yellow",
    stamina        = "light_salmon",
    health         = "red",
    power          = "steel_blue",
    rending        = "violet",
    stagger        = "terminal_background_selected",
    impact         = "sea_green",
    bleed          = "ui_zealot",
    burn           = "sienna",
    weakspot       = "green_yellow",
    corruption     = "ui_corruption_medium",
    peril          = "ui_orange_dark",
    combat_ability = "olive_drab",
    speed          = "dodger_blue",   -- ED "Precision"/Finesse colour
    electrocuted   = "citadel_stormfang",
    value          = "ui_hud_yellow_super_light",
}

-- Categories ED does not cover: hardcoded calm colours (RGB after alpha).
local CUSTOM_ED_COLORS = {
    gas = { 255, 150, 205, 80 },   -- calm acid light-green (muted version of the old damage orange)
    max_hp_hit = { 255, 180, 140, 100 },   -- MAX HP DMG/HIT -> cleave-brown, separate
    -- Non-ED categories for flat stats rendered via the local palette; colours
    -- mirror the STAT palette analogues.
    ammo          = { 255, 180, 180, 100 },  -- Max Ammo / Ammo Reserve
    grenade       = { 255, 255, 140, 40 },   -- Arc Grenade Arcs / Max Grenades / Grenade Box
    dodge         = { 255, 100, 200, 180 },  -- Effective Dodges / Sprint Dodge Angle
    cleave        = { 255, 235, 90, 160 },   -- Cleave Targets
    chain_lightning = { 255, 130, 180, 200 },-- Chain Lightning Arc/Range/Jumps
    lunge         = { 255, 120, 210, 120 },  -- Lunge Distance
    syringe       = { 255, 150, 220, 120 },  -- Syringe Duration
    ability       = { 255, 190, 150, 220 },  -- Ability / Weapon Special Charges
}

local ED_SETTING_IDS = {
    toughness      = "toughness_text_colour",
    coherency      = "coherency_text_colour",
    damage         = "damage_text_colour",
    cleave         = "cleave_text_colour",
    crit           = "crit_text_colour",
    stamina        = "stamina_text_colour",
    health         = "health_text_colour",
    power          = "power_text_colour",
    rending        = "rending_text_colour",
    stagger        = "stagger_text_colour",
    impact         = "impact_text_colour",
    bleed          = "bleed_text_colour",
    burn           = "burn_text_colour",
    weakspot       = "weakspot_text_colour",
    corruption     = "corruption_text_colour",
    peril          = "peril_text_colour",
    combat_ability = "combat_ability_text_colour",
    speed          = "finesse_text_colour",
    electrocuted   = "electrocuted_text_colour",
    value          = "numbers_text_colour",
}

-- Our stat keys -> ED category. Longest keys FIRST so substring matching is
-- deterministic: "toughness_coherency" resolves to coherency (pink), and
-- "damage_reduction" / "damage_taken" resolve to toughness, not the damage
-- orange.
local ED_STAT_CATEGORY = {
    "toughness_damage_reduction", "toughness",
    "toughness_damage_taken",     "toughness",
    "toughness_regen",            "toughness",
    "toughness_replenish",        "toughness",
    "toughness_coherency",        "coherency",
    "max_health_damage_taken_per_hit", "max_hp_hit",
    "corruption_damage_taken",    "corruption",
    "max_toughness",              "toughness",
    "damage_reduction",           "toughness",
    "damage_taken",               "toughness",
    "weakspot_damage",            "weakspot",
    "health_on_kill",             "health",
    "movement_speed",             "speed",
    "attack_speed",               "speed",
    "grenade_damage",             "damage",
    "melee_damage",               "damage",
    "ranged_damage",              "damage",
    "critical_strike",            "crit",
    "crit_chance",                "crit",
    "crit_damage",                "crit",
    "cooldown_reduction",         "combat_ability",
    "power_level",                "power",
    "max_health",                 "health",
    "coherency",                  "coherency",
    "toughness",                  "toughness",
    "gas_resistance",             "gas",
    "gas_damage_taken",           "gas",
    "resistance",                 "toughness",
    "reduction",                  "toughness",
    "damage",                     "damage",
    "stamina",                    "stamina",
    "cleave",                     "cleave",
    "electrocutes",               "electrocuted",
    "electrocuted",               "electrocuted",
    "electrocute",                "electrocuted",
    "health",                     "health",
    "power",                      "power",
    "rending",                    "rending",
    "stagger",                    "stagger",
    "impact",                     "impact",
    "weakspot",                   "weakspot",
    "corruption",                 "corruption",
    "soulblaze",                  "burn",
    "bleed",                      "bleed",
    "burn",                       "burn",
    "crit",                       "crit",
    "peril",                      "peril",
    "warp",                       "peril",
    "toxic",                      "corruption",
    "gas",                        "gas",
    "cooldown",                   "combat_ability",
    "speed",                      "speed",
    "wounds",                     "health",
    -- Flat stats (mapped to the non-ED categories above).
    "weapon_special_max_activations", "ability",
    "ability_extra_charges",      "ability",
    "max_hit_mass_attack_modifier",  "cleave",
    "chain_lightning_max_radius", "chain_lightning",
    "chain_lightning_max_angle",  "chain_lightning",
    "chain_lightning_max_jumps",  "chain_lightning",
    "arc_grenade_extra_arcs",     "grenade",
    "extra_max_amount_of_grenades", "grenade",
    "ogryn_grenade_box_cluster_amount", "grenade",
    "ammo_reserve",               "ammo",
    "ammo_max",                   "ammo",
    "lunge_distance",             "lunge",
    "syringe_duration",           "syringe",
    "sprint_dodge_reduce_angle_threshold_rad", "dodge",
    "extra_consecutive_dodges",   "dodge",
}

local ED_COLOR_CACHE = {}
local function _ed_color(cat_name)
    if ED_COLOR_CACHE[cat_name] then return ED_COLOR_CACHE[cat_name] end
    local name = ED_COLOR_NAMES[cat_name]
    if name then
        local ok_ed, ed = pcall(get_mod, "Enhanced_descriptions")
        if ok_ed and ed and ed.get then
            local ok_g, override = pcall(ed.get, ed, ED_SETTING_IDS[cat_name])
            if ok_g and type(override) == "string" and override ~= "" and Color and Color[override] then
                name = override
            end
        end
    end
    if name and Color and Color[name] then
        local ok, col = pcall(Color[name], 255, true)
        if ok and type(col) == "table" then
            local r, g, b = col[2], col[3], col[4]
            if type(r) == "number" and type(g) == "number" and type(b) == "number" then
                local c = { 255, r, g, b }
                ED_COLOR_CACHE[cat_name] = c
                return c
            end
        end
    end
    return nil
end

-- Local palette keys (longest first) for substring fallback, so suffixed/new
-- keys (e.g. ammo_reserve, block_cost, dodge_distance_modifier) resolve to a
-- colour without needing an explicit ED_STAT_CATEGORY entry. Mirrors the ED
-- substring matching semantics.
local LOCAL_COLOR_KEYS = nil
local function _local_color_keys()
    if LOCAL_COLOR_KEYS then return LOCAL_COLOR_KEYS end
    local seen, out = {}, {}
    local function add(t)
        for k in pairs(t) do
            local lk = string.lower(k)
            if not seen[lk] then
                seen[lk] = true
                out[#out + 1] = lk
            end
        end
    end
    add(SYN_STAT_COLORS)
    add(STAT_COLORS)
    table.sort(out, function(a, b) return #a > #b end)
    LOCAL_COLOR_KEYS = out
    return out
end

-- One lookup for stat keyword colors: ED palette first, then local fallbacks.
local function _stat_color(stat_name)
    local lower = string.lower(stat_name or "")
    for i = 1, #ED_STAT_CATEGORY, 2 do
        if string.find(lower, ED_STAT_CATEGORY[i], 1, true) then
            local cat = ED_STAT_CATEGORY[i + 1]
            local c = _ed_color(cat)
            if not c then c = CUSTOM_ED_COLORS[cat] end
            if c then return c end
        end
    end
    local sc = SYN_STAT_COLORS[lower] or STAT_COLORS[lower]
    if sc then return sc end
    for _, k in ipairs(_local_color_keys()) do
        if string.find(lower, k, 1, true) then
            return SYN_STAT_COLORS[k] or STAT_COLORS[k]
        end
    end
    return COLORS.neutral
end

-- Calculator value numbers follow ED's number colour.
do
    local vc = _ed_color("value")
    if vc then COLORS.value = vc end
end

local STAT_LABELS = StatModel.LABELS

local FONT = "machine_medium"

local VALID_FONTS = {
    machine_medium = true,
    friz_quadrata = true,
    friz_quadrata_regular = true,
    rexlia = true,
    arial = true,
    proxima_nova_bold = true,
    proxima_nova_medium = true,
    proxima_nova_light = true,
    proxima_nova_regular = true,
    itc_novarese_medium = true,
    itc_novarese_bold = true,
}

local function _get_font()
    local f = mod:get("font_type")
    if f and f ~= "" and VALID_FONTS[f] then return f end
    return FONT
end

local function _get_font_size(base_size)
    local sz = mod:get("font_size")
    if sz and sz > 0 then return sz end
    return base_size or 12
end

-- Truncate a label so it can never overflow its column (prevents the
-- "text overlapping other parameters" problem when the font is enlarged).
local function _truncate(label, max_chars)
    if not label or max_chars <= 0 then return label end
    if #label <= max_chars then return label end
    if max_chars <= 1 then return (label:sub(1, 1) or "") end
    return label:sub(1, max_chars - 1) .. "…"
end

local function _apply_opacity(color)
    local mult = mod:get("ui_opacity") or 1.0
    mult = math.max(0.1, math.min(1.0, mult))
    return { color[1], math.floor(color[2] * mult), math.floor(color[3] * mult), math.floor(color[4] * mult) }
end

local function _panel_bg_color()
    local mult = mod:get("panel_opacity") or 1.0
    mult = math.max(0.0, math.min(1.0, mult))
    local c = COLORS.background
    return { math.floor(c[1] * mult), c[2], c[3], c[4] }
end

local function _color_tag(color)
    local c = _apply_opacity(color)
    return string.format("{#color(%d,%d,%d)}", c[2], c[3], c[4])
end

-- The talent_icon_container material draws a white ring when icon is missing or
-- invalid, so every icon path must be a real game asset before we give it size.
local function _valid_icon(path)
    return type(path) == "string" and path:match("^content/") and path or ""
end

local function _stat_name_color(stat_name)
    return _stat_color(stat_name)
end

-- Per-rule-8 color for the characteristic word inside a synergy line.
local function _synergy_stat_color(stat_name)
    if not stat_name then return COLORS.neutral end
    return _stat_color(stat_name)
end

-- Stat-keyword highlight colors for descriptions/tooltips (ED palette first,
-- SYN_STAT_COLORS / STAT_COLORS as fallback). Built once.
local DESC_COLOR_KEYS = nil
local function _build_desc_color_keys()
    DESC_COLOR_KEYS = {}
    for k, _ in pairs(SYN_STAT_COLORS) do
        local lk = string.lower(k)
        if DESC_COLOR_KEYS[lk] == nil then DESC_COLOR_KEYS[lk] = _stat_color(lk) end
    end
    for k, _ in pairs(STAT_COLORS) do
        local lk = string.lower(k)
        if DESC_COLOR_KEYS[lk] == nil then DESC_COLOR_KEYS[lk] = _stat_color(lk) end
    end
end

-- Sanitize a description before render: strip leftover {placeholder} templates
-- and bare loc_/LOC_ keys (e.g. stale pinned descriptions cached before the
-- localize_desc fix) so raw localization keys never reach the panel.
local function _sanitize_desc(desc)
    if type(desc) ~= "string" then return desc end
    local s = desc:gsub("{#[^}]*}", ""):gsub("{%s*[%w_]+%s*:?[^}]*}", "")
    s = s:gsub("<[Uu]nlocalized[^>]*>", "")
    s = s:gsub("%f[%a][Ll][Oo][Cc]_[%w_]+", "")
    s = s:gsub("^%s+", ""):gsub("%s+$", "")
    return s ~= "" and s or "No description available"
end

-- Highlight stat keywords with word boundaries only, so "Block" does not match
-- inside "Blocking" (a combat state, not a stat). Longer keys are matched first
-- so short keys never steal a prefix of a longer one. Keywords that Enhanced
-- Descriptions already wrapped in its own {#color(...)} block are left alone.
local function _colorize_text(text)
    if not text or text == "" then return "" end
    if not DESC_COLOR_KEYS then _build_desc_color_keys() end
    local keys = {}
    for k in pairs(DESC_COLOR_KEYS) do keys[#keys + 1] = k end
    table.sort(keys, function(a, b) return #a > #b end)
    local result = text
    for _, key in ipairs(keys) do
        local col = DESC_COLOR_KEYS[key]
        if col then
            local tag = _color_tag(col)
            local pat = "%f[%a]" .. key .. "%f[%A]"
            -- A trailing sentinel lets a keyword at the very end of the string match.
            local lower = string.lower(result)
            local s, e = string.find(lower .. " ", pat)
            while s do
                local added = 0
                -- Skip keywords already wrapped in an open {#color(...)} block
                -- (description markup), so we never double-color them.
                local prefix = result:sub(1, s - 1)
                local depth = 0
                for _ in prefix:gmatch("{#color%b()}") do depth = depth + 1 end
                for _ in prefix:gmatch("{#reset%b()}") do depth = depth - 1 end
                if depth <= 0 then
                    local word = result:sub(s, e)
                    local after = result:sub(e + 1)
                    result = prefix .. tag .. word .. "{#reset()}" .. after
                    added = string.len(tag) + string.len("{#reset()}")
                end
                lower = string.lower(result)
                s, e = string.find(lower .. " ", pat, e + 1 + added)
            end
        end
    end
    return result
end

-- Short "(...)" snippet for a synergy source: the trigger condition when present,
-- otherwise a trimmed description snippet for talents whose description is
-- missing/broken. Pure stat-value lines ("+10% Toughness") are skipped because
-- the fmt already shows them. Returns "" when there is nothing useful to add.
local function source_snippet(s)
    if type(s) ~= "table" then return "" end
    if s.condition and s.condition ~= "" then
        local cond = (tostring(s.condition):gsub("<[Uu]nlocalized[^>]*>", "")):gsub("^%s+", ""):gsub("%s+$", "")
        if cond ~= "" then return "  (" .. cond .. ")" end
    end
    if s.desc and s.desc ~= "" and not s.desc:match("^LOC_") then
        local d = (s.desc:gsub("{#[^}]*}", "")):gsub("<[Uu]nlocalized[^>]*>", ""):gsub("%s+", " "):gsub("^%s+", ""):gsub("%s+$", "")
        if d == "" then return "" end
        if #d > 50 then d = d:sub(1, 47) .. "..." end
        if not d:match("^[+%-]?%d") then
            return "  (" .. d .. ")"
        end
    end
    return ""
end

-- Category order/keywords/merge logic and value formatting live in StatModel.
local category_order = StatModel.CATEGORY_ORDER
local category_colors = {
    offensive = COLORS.offensive,
    defensive = COLORS.defensive,
    utility   = COLORS.utility,
}

local function categorize_stats(stats)
    return StatModel.categorize(stats)
end

local function format_stat_value(stat)
    return StatModel.format_value(stat)
end

local function get_panel_data(sttm)
    if not sttm then return nil end

    local build = sttm.get_current_build()
    local stats = sttm.get_current_stats()
    local synergies = sttm.get_current_synergies()

    if not build then
        dlog.write("get_panel_data: no build data yet")
        if not get_panel_data._nil_diag then
            get_panel_data._nil_diag = true
            local m = rawget(_G, "STTM")
            local th = m and m.talent_tree_hooks
            pcall(function()
                local tids = th and th.get_talent_ids and th.get_talent_ids()
                local view = th and th.get_view and th.get_view()
                dlog.write("get_panel_data: nil-build diag tids=" .. tostring(tids and #tids or 0)
                    .. " view=" .. tostring(view ~= nil)
                    .. " ids=" .. tostring(tids and (#tids > 0 and table.concat(tids, ",") or "empty") or "none"))
            end)
        end
        return nil
    end

    local stat_count = 0
    if stats then
        for _ in pairs(stats.flat_stats or {}) do stat_count = stat_count + 1 end
        for _ in pairs(stats.percentage_stats or {}) do stat_count = stat_count + 1 end
        for _ in pairs(stats.armor_type_bonuses or {}) do stat_count = stat_count + 1 end
    end

    local parser = sttm.talent_parser
    local talent_data_loaded = parser and parser.is_data_loaded and parser.is_data_loaded() or #(build.talent_ids or {}) > 0

    -- (debug: get_panel_data spam disabled; see RENDER below for synergy output)


    -- Build name detection via BetterLoadouts / LoadoutNames / profile index
    local build_name = nil
    pcall(function()
        local bl = get_mod("BetterLoadouts")
        if bl then
            if bl.get_active_profile_name then build_name = bl:get_active_profile_name() end
            if not build_name and bl._active_profile_name then build_name = bl._active_profile_name end
        end
        if not build_name then
            local ln = get_mod("LoadoutNames")
            if ln then
                if ln.get_active_profile_name then build_name = ln:get_active_profile_name() end
                if not build_name and ln._active_profile_name then build_name = ln._active_profile_name end
            end
        end
        -- Fallback: check view's profile preset index
        if not build_name then
            local view = sttm.talent_tree_hooks and sttm.talent_tree_hooks.get_view and sttm.talent_tree_hooks.get_view()
            if view and view._profile_index then
                build_name = "Profile #" .. tostring(view._profile_index + 1)
            end
        end
    end)

    local comparison = nil
    if mod:get("show_comparison") ~= false and sttm.get_comparison_display then
        local ok, disp = pcall(sttm.get_comparison_display)
        if ok then comparison = disp end
    end

    -- Cached per-archetype patch summary (table lookup, no allocation).
    local patch_info = nil
    if sttm.patch_tracker and sttm.patch_tracker.get_archetype_summary then
        patch_info = sttm.patch_tracker.get_archetype_summary(build.archetype or "unknown")
    end

    return {
        archetype = build.archetype or "unknown",
        stats = stats,
        synergies = synergies,
        stat_count = stat_count,
        talent_ids = build.talent_ids or {},
        talent_data_loaded = talent_data_loaded,
        patch_changes = patch_info and patch_info.has_changes or false,
        patch_info = patch_info,
        build_name = build_name,
        comparison = comparison,
    }
end

function TalentOverlayWidget.create_definition()
    local passes = {}

    table.insert(passes, {
        pass_type = "rect",
        style_id = "bg",
        style = {
            color = COLORS.hidden,
            offset = { 0, 0, 0 },
            size = { PANEL_W, 400 },
        },
    })

    for _, edge in ipairs({ "top", "bottom", "left", "right" }) do
        table.insert(passes, {
            pass_type = "rect",
            style_id = "border_" .. edge,
            style = {
                color = COLORS.hidden,
            },
        })
    end

    for i = 1, MAX_LINES do
        local id = string.format("line_%02d", i)
        table.insert(passes, {
            pass_type = "text",
            style_id = id,
            value_id = id,
            value = "",
            style = {
                font_type = FONT,
                font_size = 18,
                text_color = COLORS.hidden,
                offset = { PADDING, 0, 2 },
                size = { PANEL_W - PADDING * 2, LINE_H },
                text_horizontal_alignment = "left",
                text_vertical_alignment = "center",
                word_wrap = true,
                use_markup = true,
            },
        })
        local vid = "val_" .. id
        table.insert(passes, {
            pass_type = "text",
            style_id = vid,
            value_id = vid,
            value = "",
            style = {
                font_type = FONT,
                font_size = 18,
                text_color = COLORS.hidden,
                offset = { PADDING, 0, 2 },
                size = { 80, LINE_H },
                text_horizontal_alignment = "right",
                text_vertical_alignment = "center",
                word_wrap = false,
                use_markup = true,
            },
        })
    end

    for i = 1, 4 do
        local id = string.format("sep_%d", i)
        table.insert(passes, {
            pass_type = "rect",
            style_id = id,
            style = {
                color = COLORS.hidden,
                offset = { PADDING, 0, 1 },
                size = { PANEL_W - PADDING * 2, 1 },
            },
        })
    end

    for _, btn in ipairs({ "resize_down", "resize_up", "resize_reset" }) do
        table.insert(passes, {
            pass_type = "hotspot",
            style_id = btn,
            content_id = btn,
            style = {
                offset = { 0, 0, 4 },
                size = { 60, 20 },
                color = { 180, 60, 60, 60 },
            },
            content = {
                hotspot = {},
            },
        })
        table.insert(passes, {
            pass_type = "text",
            style_id = btn .. "_label",
            value_id = btn .. "_label",
            value = "",
            style = {
                font_type = FONT,
                font_size = 16,
                text_color = COLORS.header,
                offset = { 0, 0, 5 },
                size = { 60, 20 },
                text_horizontal_alignment = "center",
                text_vertical_alignment = "center",
            },
        })
    end

    -- Minimize button (top-right corner)
    table.insert(passes, {
        pass_type = "hotspot",
        style_id = "minimize_btn",
        content_id = "minimize_btn",
        style = {
            offset = { 0, 0, 6 },
            size = { 28, 28 },
            color = { 200, 60, 60, 20 },
        },
        content = {
            hotspot = {},
        },
    })
    table.insert(passes, {
        pass_type = "text",
        style_id = "minimize_btn_label",
        value_id = "minimize_btn_label",
        value = "_",
        style = {
            font_type = FONT,
            font_size = 18,
            text_color = COLORS.header,
            offset = { 0, 0, 7 },
            size = { 28, 28 },
            text_horizontal_alignment = "center",
            text_vertical_alignment = "center",
        },
    })

    -- Search clear button (X next to search field)
    table.insert(passes, {
        pass_type = "hotspot",
        style_id = "search_clear_btn",
        content_id = "search_clear_btn",
        style = {
            offset = { 0, 0, 8 },
            size = { 24, 24 },
            color = { 120, 180, 80, 80 },
        },
        content = {
            hotspot = {},
        },
    })
    table.insert(passes, {
        pass_type = "text",
        style_id = "search_clear_btn_label",
        value_id = "search_clear_btn_label",
        value = "X",
        style = {
            font_type = FONT,
            font_size = 14,
            text_color = { 255, 220, 140, 140 },
            offset = { 0, 0, 9 },
            size = { 24, 24 },
            text_horizontal_alignment = "center",
            text_vertical_alignment = "center",
        },
    })

    -- Detail view icon (uses talent_icon_container material for proper rendering)
    table.insert(passes, {
        pass_type = "texture",
        style_id = "detail_icon",
        value_id = "detail_icon",
        value = "content/ui/materials/frames/talents/talent_icon_container",
        style = {
            size = { 0, 0 },
            offset = { PADDING, PADDING, 5 },
            color = COLORS.hidden,
            material_values = {
                frame = "content/ui/textures/frames/talents/circular_frame",
                icon_mask = "content/ui/textures/frames/talents/circular_frame_mask",
                icon = "",
                gradient_map = "content/ui/textures/color_ramps/talent_default",
                intensity = 0,
                saturation = 1,
            },
        },
    })

    -- Hover icon (uses talent_icon_container material for proper rendering)
    table.insert(passes, {
        pass_type = "texture",
        style_id = "hover_icon",
        value_id = "hover_icon",
        value = "content/ui/materials/frames/talents/talent_icon_container",
        style = {
            size = { 0, 0 },
            offset = { 0, 0, 5 },
            color = COLORS.hidden,
            material_values = {
                frame = "content/ui/textures/frames/talents/circular_frame",
                icon_mask = "content/ui/textures/frames/talents/circular_frame_mask",
                icon = "",
                gradient_map = "content/ui/textures/color_ramps/talent_default",
                intensity = 0,
                saturation = 1,
            },
        },
    })

    -- Hover tooltip line
    table.insert(passes, {
        pass_type = "text",
        style_id = "tooltip_line",
        value_id = "tooltip_line",
        value = "",
        style = {
            font_type = FONT,
            font_size = 11,
            text_color = COLORS.hidden,
            offset = { PADDING, 0, 10 },
            size = { PANEL_W - PADDING * 2, SMALL_LINE_H * 2 },
            text_horizontal_alignment = "left",
            text_vertical_alignment = "top",
            word_wrap = true,
            use_markup = true,
        },
    })

    -- Synergy hover hotspots (one per synergy title line, positioned in _apply_lines)
    for i = 1, MAX_SYN_HOT do
        local hid = string.format("syn_hover_%02d", i)
        table.insert(passes, {
            pass_type = "hotspot",
            style_id = hid,
            content_id = hid,
            style = {
                offset = { 0, 0, 9 },
                size = { 0, 0 },
                color = { 0, 0, 0, 0 },
            },
            content = {
                hotspot = {},
            },
        })
    end

    -- Per-talent icons for the HOVERED synergy: one icon pass per source, shown
    -- as a row at the bottom of the panel next to the tooltip text.
    for i = 1, MAX_SYN_ICONS do
        local iid = string.format("syn_icon_%02d", i)
        table.insert(passes, {
            pass_type = "texture",
            style_id = iid,
            value_id = iid,
            value = "content/ui/materials/frames/talents/talent_icon_container",
            style = {
                size = { 0, 0 },
                offset = { 0, 0, 8 },
                color = COLORS.hidden,
                material_values = {
                    frame = "content/ui/textures/frames/talents/circular_frame",
                    icon_mask = "content/ui/textures/frames/talents/circular_frame_mask",
                    icon = "",
                    gradient_map = "content/ui/textures/color_ramps/talent_default",
                    intensity = 0,
                    saturation = 1,
                },
            },
        })
    end

    -- Stat-row hover hotspots (show which talents grant a bonus on hover)
    for i = 1, MAX_STAT_HOT do
        local hid = string.format("stat_hover_%02d", i)
        table.insert(passes, {
            pass_type = "hotspot",
            style_id = hid,
            content_id = hid,
            style = {
                offset = { 0, 0, 9 },
                size = { 0, 0 },
                color = { 0, 0, 0, 0 },
            },
            content = {
                hotspot = {},
            },
        })
    end

    return passes
end

function TalentOverlayWidget.update(widget, sttm)
    if not widget then return end

    if not sttm then
        dlog.write("update: sttm global nil")
        TalentOverlayWidget._show_waiting(widget, nil)
        return
    end

    local data = get_panel_data(sttm)
    if not data then
        TalentOverlayWidget._show_waiting(widget, sttm)
        return
    end

    -- Transient pinned-talent tooltip state, rebuilt each frame.
    widget._sttm_pinned_desc = nil
    widget._sttm_pinned_title = nil
    widget._sttm_pinned_rect = nil
    widget._sttm_pinned_title_y = nil

    -- Compact/minimized state: single line with buttons
    if widget._sttm_compact then
        widget._detail_mode = nil
    widget.style.detail_icon.color = COLORS.hidden
    widget.style.detail_icon.size = { 0, 0 }
    widget.style.detail_icon.material_values.icon = ""
    widget.style.hover_icon.color = COLORS.hidden
    widget.style.hover_icon.size = { 0, 0 }
    widget.style.hover_icon.material_values.icon = ""

    -- Hide search clear in compact
    widget.style.search_clear_btn.color = COLORS.hidden
    widget.style.search_clear_btn.size = { 0, 0 }
    widget.style.search_clear_btn_label.text_color = COLORS.hidden
    widget.style.search_clear_btn_label.size = { 0, 0 }
        TalentOverlayWidget._apply_compact(widget, data)
        return
    end

    -- Store selected result info for later (appended after synergies)
    local selected_node = nil
    if widget._sttm_selected_result then
        widget._sttm_hover_icon_active = nil
        widget.style.hover_icon.color = COLORS.hidden
        widget.style.hover_icon.size = { 0, 0 }
        widget.style.hover_icon.material_values.icon = ""
        local sf = sttm.search_filter_ui
        local results = sf and sf.get_results and sf.get_results() or {}
        local idx = widget._sttm_selected_result
        if idx > 0 and idx <= #results then
            selected_node = results[idx]
            widget._sttm_cached_selected = selected_node
        elseif widget._sttm_cached_selected then
            selected_node = widget._sttm_cached_selected
        end
    else
        widget._sttm_cached_selected = nil
    end

    local overlay = sttm.talent_tree_overlay
    widget._detail_mode = nil
    widget.style.detail_icon.color = COLORS.hidden
    widget.style.detail_icon.size = { 0, 0 }
    widget.style.detail_icon.material_values.icon = ""
    -- Use SearchFilterUI directly for search state (more reliable than overlay)
    local sf = sttm.search_filter_ui
    local search_query = sf and sf.get_query and sf.get_query() or ""
    local search_active = search_query ~= ""
    local search_results = search_active and sf and sf.get_results and sf.get_results() or {}
    local diff_active = overlay and overlay.is_diff_mode and overlay.is_diff_mode()

    local lines = {}
    local header_text = "passive bonuses calculation"
    if diff_active then
        header_text = header_text .. " [DIFF]"
    elseif search_active then
        header_text = header_text .. " [SEARCH]"
    end
    table.insert(lines, { text = header_text, color = COLORS.header, font_size = 16, h = HEADER_H })

    table.insert(lines, { text = string.upper(data.archetype or ""), color = COLORS.subheader, font_size = 12, h = SMALL_LINE_H })

    if data.build_name then
        table.insert(lines, { text = "Build: " .. data.build_name, color = COLORS.synergy, font_size = 12, h = SMALL_LINE_H })
    end

    local status = string.format("Talents: %d", #(data.talent_ids or {}))
    if not data.talent_data_loaded then
        status = status .. " | PARSING..."
    end
    table.insert(lines, {
        text = status,
        color = COLORS.light_text, font_size = 12, h = SMALL_LINE_H,
    })

    local tree_width_str = ""
    if sttm.tree_resizer then
        local ws = sttm.tree_resizer.get_width_scale()
        tree_width_str = string.format("TREE SIZE: %.0f%%", ws * 100)
    end
    if tree_width_str ~= "" then
        table.insert(lines, {
            text = tree_width_str,
            color = COLORS.light_text, font_size = 12, h = SMALL_LINE_H,
        })
    end

    -- Patch-change badge: one compact line by default; click to expand the
    -- added / removed / changed list. Populated once per session by
    -- PatchTracker.update after the talent parser finishes.
    local pinfo = data.patch_info
    if pinfo and pinfo.has_changes then
        local c = pinfo.counts or {}
        local parts = {}
        if (c.added or 0) > 0 then parts[#parts + 1] = "+" .. c.added end
        if (c.removed or 0) > 0 then parts[#parts + 1] = "-" .. c.removed end
        if (c.changed or 0) > 0 then parts[#parts + 1] = "~" .. c.changed end
        local expanded = widget._sttm_show_patch_details
        table.insert(lines, { sep = true })
        table.insert(lines, {
            patch_badge = true,
            text = string.format("[!] PATCH: %s   (click to %s)",
                table.concat(parts, " "), expanded and "hide" or "show"),
            color = COLORS.warning, font_size = 12, h = SMALL_LINE_H,
        })
        if expanded then
            local function add_group(label, list, col, sign)
                list = list or {}
                if #list == 0 then return end
                table.insert(lines, {
                    text = string.format("  %s (%d)", label, #list),
                    color = COLORS.subheader, font_size = 11, h = SMALL_LINE_H,
                })
                for i = 1, math.min(#list, PATCH_LIST_MAX) do
                    local it = list[i]
                    table.insert(lines, {
                        text = "    " .. sign .. " " .. _truncate(tostring(it.name or it.node_id or "?"), 60),
                        color = col, font_size = 11, h = SMALL_LINE_H,
                    })
                end
                if #list > PATCH_LIST_MAX then
                    table.insert(lines, {
                        text = "    ... and " .. (#list - PATCH_LIST_MAX) .. " more",
                        color = COLORS.neutral, font_size = 11, h = SMALL_LINE_H,
                    })
                end
            end
            add_group("Added", pinfo.added, COLORS.positive, "+")
            add_group("Removed", pinfo.removed, COLORS.warning, "-")
            add_group("Changed", pinfo.changed, COLORS.synergy, "~")
            table.insert(lines, {
                patch_mark_seen = true,
                text = "  [ mark as seen ]",
                color = COLORS.neutral, font_size = 11, h = SMALL_LINE_H,
            })
            table.insert(lines, { gap = GAP })
        end
    end

    -- Search results mode
    if search_active then
        table.insert(lines, { sep = true })
        table.insert(lines, {
            text = string.format("[?] SEARCH: \"%s\" (%d results)", search_query, #search_results),
            color = COLORS.search, font_size = 14, h = LINE_H,
        })
        if #search_results > 0 then
            -- Column layout for the result list. The ordered set (all name
            -- matches first, then description matches) flows row-by-row into
            -- columns so results are never cut off and the right side stays
            -- useful. Hover/click hit-testing uses the per-cell geometry
            -- recorded in _apply_search_columns.
            local header_fs = math.min(_get_font_size(9), 11)
            local header_font = "proxima_nova_light"
            local groups = {
                { label = "By name:", pri = 1, items = {} },
                { label = "By description:", pri = 2, items = {} },
            }
            for _, g in ipairs(groups) do
                for i, node in ipairs(search_results) do
                    if (node.priority or 2) == g.pri then
                        g.items[#g.items + 1] = { index = i, node = node, num = #g.items + 1 }
                    end
                end
            end
            local all = {}
            for _, g in ipairs(groups) do
                if #g.items > 0 then
                    all[#all + 1] = { header = g.label, header_fs = header_fs, header_font = header_font }
                    for _, it in ipairs(g.items) do
                        all[#all + 1] = it
                    end
                end
            end
            local rows_per_col = 12
            local cols = #all > 0 and math.max(1, math.min(4, math.ceil(#all / rows_per_col))) or 1
            local shown = #all > 0 and math.min(#all, rows_per_col * cols) or 0
            local col_w = math.floor((PANEL_W - PADDING * (cols + 1)) / cols)
            local col_x = {}
            for c = 1, cols do col_x[c] = PADDING + (col_w + PADDING) * (c - 1) end
            widget._sttm_result_cols = cols
            widget._sttm_result_col_x = col_x
            widget._sttm_result_col_w = col_w
            widget._sttm_result_rows = {}
            local fs12 = _get_font_size(12)
            local cell_chars = math.max(8, math.floor((col_w - 6) / math.max(6, fs12 * 0.5)))
            -- Pre-format all cell texts (headers + items).
            local all_fmt = {}
            for ci = 1, #all do
                local item = all[ci]
                if item.header then
                    all_fmt[ci] = { header = item.header, header_fs = item.header_fs, header_font = item.header_font }
                else
                    local t = item.node
                    local type_str = ""
                    if t and t.talent then
                        if t.talent.talent_type == "blitz" or t.talent.is_blitz then type_str = " [B]"
                        elseif t.talent.talent_type == "aura" or t.talent.is_aura then type_str = " [A]"
                        elseif t.talent.talent_type == "keystone" or t.talent.is_keystone then type_str = " [K]"
                        end
                    end
                    local txt = string.format("%d. %s%s", item.num, t and t.name or "?", type_str)
                    all_fmt[ci] = { text = _truncate(txt, cell_chars), result_index = item.index }
                end
            end
            -- Build row-major grid: grid[row][col] = formatted cell or nil.
            local grid = {}
            for ci = 0, shown - 1 do
                local c = math.floor(ci / rows_per_col) + 1
                local r = (ci % rows_per_col) + 1
                grid[r] = grid[r] or {}
                grid[r][c] = all_fmt[ci + 1]
            end
            table.insert(lines, {
                search_columns = true,
                grid = grid,
                cols = cols,
                rows_per_col = rows_per_col,
                col_x = col_x,
                col_w = col_w,
                h = SMALL_LINE_H,
                total = #all,
                shown = shown,
            })
        else
            table.insert(lines, {
                text = "  No results",
                color = COLORS.neutral, font_size = 12, h = SMALL_LINE_H,
            })
        end
        -- Tooltip for hovered result (set BEFORE _apply_lines so it renders)
        if widget._sttm_hovered and search_results and #search_results > 0 then
            local hi = widget._sttm_hovered
            if hi <= #search_results then
                local hr = search_results[hi]
                if hr and hr.name then
                    local tip = hr.name
                    if hr.talent and hr.talent.talent_type then
                        tip = tip .. " [" .. string.upper(hr.talent.talent_type) .. "]"
                    end
                    if hr.description and #hr.description > 0 then
                        tip = tip .. "\n" .. _colorize_text(hr.description:sub(1, 200))
                    end
                    widget._sttm_tooltip = tip

                    -- Show talent icon in hover_icon pass
                    local icon_path = _valid_icon(hr.icon)
                    if icon_path == "" then
                        icon_path = _valid_icon(hr.talent and (hr.talent.icon or hr.talent.large_icon or hr.talent.small_icon or hr.talent.hud_icon))
                    end
                    if icon_path ~= "" then
                        widget.content.hover_icon = "content/ui/materials/frames/talents/talent_icon_container"
                        widget.style.hover_icon.material_values.icon = icon_path
                        widget.style.hover_icon.color = _apply_opacity({255, 255, 255, 220})
                        widget.style.hover_icon.size = { 32, 32 }
                        widget._sttm_hover_icon_active = true
                    else
                        widget.style.hover_icon.color = COLORS.hidden
                        widget.style.hover_icon.size = { 0, 0 }
                        widget.style.hover_icon.material_values.icon = ""
                        widget._sttm_hover_icon_active = nil
                    end
                end
            else
                widget.style.hover_icon.color = COLORS.hidden
                widget.style.hover_icon.size = { 0, 0 }
                widget._sttm_hover_icon_active = nil
            end
        else
            widget.style.hover_icon.color = COLORS.hidden
            widget.style.hover_icon.size = { 0, 0 }
            widget._sttm_hover_icon_active = nil
        end
        -- Selected talent detail block (icon + tooltip at bottom, no inline text)
        -- Skip when a search result is hovered so the hovered talent's tooltip wins.
        if selected_node and not widget._sttm_hovered then
            local nt = selected_node.talent
            local icon_path = _valid_icon(selected_node.icon)
            if icon_path == "" then
                icon_path = _valid_icon(nt and (nt.icon or nt.large_icon or nt.small_icon or nt.hud_icon))
            end
            if icon_path ~= "" then
                widget.content.detail_icon = "content/ui/materials/frames/talents/talent_icon_container"
                widget.style.detail_icon.material_values.icon = icon_path
                widget.style.detail_icon.color = _apply_opacity({255, 255, 255, 220})
                widget.style.detail_icon.size = { 40, 40 }
                widget._detail_mode = true
            else
                widget.style.detail_icon.color = COLORS.hidden
                widget.style.detail_icon.size = { 0, 0 }
                widget.style.detail_icon.material_values.icon = ""
                widget._detail_mode = nil
            end

            local type_str = ""
            if nt then
                if nt.talent_type == "blitz" then type_str = " [BLITZ]"
                elseif nt.talent_type == "aura" then type_str = " [AURA]"
                elseif nt.talent_type == "keystone" then type_str = " [KEYSTONE]" end
            end
            local title = (selected_node.name or "?") .. type_str
            local desc = _sanitize_desc(selected_node.description) or "No description available"
            widget._sttm_tooltip = title .. "\n" .. _colorize_text(desc)
        else
            widget._detail_mode = nil
            widget.style.detail_icon.color = COLORS.hidden
            widget.style.detail_icon.size = { 0, 0 }
        end

        widget._sttm_search_active = search_active
        -- Stat columns are not drawn in search mode; drop any stale row map so
        -- the stat-click hit-test cannot select a stat that is not on screen.
        widget._sttm_stat_rows = {}
    TalentOverlayWidget._apply_lines(widget, lines)
        dlog.write("update: rendered search mode (" .. tostring(#search_results) .. " results)")
        return
    end

    -- Stats mode (gated by enable_stat_simulator; stat breakdown gated by show_passive_bonuses)
    if mod:get("enable_stat_simulator") ~= false then
        table.insert(lines, { sep = true })

        if data.stats and data.talent_data_loaded then
            if mod:get("show_passive_bonuses") ~= false then
                table.insert(lines, { columns = true, stats = data.stats })
                widget._sttm_tid_to_name = data.stats.tid_to_name or {}
                -- tid -> icon map for stat-hover rows: full coverage from the
                -- stats result (every contributing talent), with synergy sources
                -- as fallback for anything the stats pass missed.
                do
                    local tm = {}
                    local full = (type(data.stats.tid_to_icon) == "table") and data.stats.tid_to_icon or {}
                    for tid, ic in pairs(full) do
                        local v = _valid_icon(ic)
                        if v ~= "" then tm[tid] = v end
                    end
                    if type(data.synergies) == "table" then
                        for _, syn in ipairs(data.synergies) do
                            for _, s in ipairs(syn.source_names or {}) do
                                local tid = type(s) == "table" and s.tid or nil
                                local ic = type(s) == "table" and _valid_icon(s.icon) or ""
                                if tid and not tm[tid] and ic ~= "" then tm[tid] = ic end
                            end
                        end
                    end
                    widget._sttm_tid_icons = tm
                end
            end
            widget._sttm_waiting = nil
        elseif data.stats and not data.talent_data_loaded then
            table.insert(lines, {
                text = "Parsing talent data... (retrying)",
                color = COLORS.warning, font_size = 12, h = SMALL_LINE_H,
            })
        else
            table.insert(lines, {
                text = "No stats available",
                color = COLORS.neutral, font_size = 12, h = SMALL_LINE_H,
            })
        end
    end

    -- Synergies
    if data.synergies and #data.synergies > 0 then
        local syn_type_colors = {
            archetype = COLORS.header,
            dps = COLORS.positive,
            survivability = COLORS.defensive,
            synergy_pair = COLORS.value,
            build = COLORS.ability,
            stacking = COLORS.synergy,
            complementary = COLORS.positive,
            info = COLORS.neutral,
            warning = COLORS.warning,
        }
        table.insert(lines, { sep = true })
        table.insert(lines, {
            text = string.format("[*] SYNERGIES (%d)", #data.synergies),
            color = COLORS.synergy, font_size = 14, h = LINE_H,
        })

        for idx, syn in ipairs(data.synergies) do
            -- Keep the whole synergy line yellow via the widget style.
            -- Inline {#color()} markup is not used here because the engine can
            -- leave a stray glyph after the closing tag on this text pass.
            local syn_color = COLORS.synergy
            local head = syn.title or syn.description or "Unknown"
            local label = syn.stat_label
                or (StatModel.label and StatModel.label(syn.primary_stat))
                or tostring(syn.primary_stat or "")
            local cnt = syn.count or (tonumber(tostring(head):match("^(%d+)")) or 0)
            local vstr = syn.value_str or ""
            local txt = string.format("  %d talents stack ", cnt)
                .. _color_tag(_synergy_stat_color(syn.primary_stat)) .. label .. "{#reset()}"
                .. string.format(": %s", vstr)
            table.insert(lines, {
                text = txt,
                color = syn_color, font_size = 13, h = LINE_H,
                synergy_index = idx,
                synergy_sources = syn.source_names,
                synergy_info = { description = syn.description, detail = syn.detail, title = head, primary_stat = syn.primary_stat },
            })
        end
        -- Hovered synergy: a SEPARATE block BELOW the synergy list (inside the
        -- panel), listing the contributing talents with their bonus and a
        -- per-keyword colored condition. Rendered after the whole synergy loop
        -- so it never lands between the rows (interleaving caused flicker and
        -- made the source list show "at the place of the synergies").
        if widget._sttm_hovered_synergy then
            local hs = data.synergies[widget._sttm_hovered_synergy]
            if hs and hs.source_names and #hs.source_names > 0 then
                table.insert(lines, { sep = true })
                for _, s in ipairs(hs.source_names) do
                    local line = _colorize_text(s.name or "?")
                    if s.fmt and s.fmt ~= "" then line = line .. ": " .. s.fmt end
                    local snip = source_snippet(s)
                    if snip ~= "" then line = line .. " " .. _colorize_text(snip) end
                    table.insert(lines, {
                        text = "  - " .. line,
                        color = COLORS.light_text, font_size = 12, h = SMALL_LINE_H,
                    })
                end
            end
        end
        table.insert(lines, { gap = GAP })
        dlog.write("[RENDER] synergies=" .. tostring(#data.synergies) .. " header_y set=" .. tostring(widget._sttm_synergy_start_y ~= nil) .. " line1_color=synergy")
        for i, syn in ipairs(data.synergies) do
            local srcs = syn.source_names or {}
            local icons = {}
            for _, s in ipairs(srcs) do icons[#icons + 1] = tostring(s.icon or "NIL") end
            dlog.write("[RENDER]   syn[" .. tostring(i) .. "] title=" .. tostring(syn.title or syn.description or "?")
                .. " label=" .. tostring(syn.stat_label or syn.primary_stat) .. " primary=" .. tostring(syn.primary_stat)
                .. " cnt=" .. tostring(syn.count) .. " val=" .. tostring(syn.value_str or "")
                .. " icons=" .. tostring(#icons) .. " (" .. table.concat(icons, ", ") .. ")")
        end
    end

    -- Build comparison (vs previous build), gated by show_comparison setting
    local cmp = data.comparison
    if cmp then
        table.insert(lines, { sep = true })
        table.insert(lines, {
            text = string.format("[~] %s", cmp.header or "Build Comparison"),
            color = COLORS.header, font_size = 14, h = LINE_H,
        })
        if cmp.summary then
            table.insert(lines, {
                text = "  " .. _colorize_text(cmp.summary),
                color = COLORS.light_text, font_size = 10, h = SMALL_LINE_H,
            })
        end
        for i = 1, math.min(#(cmp.talent_changes or {}), 8) do
            local tc = cmp.talent_changes[i]
            local sign = tc.type == "added" and "+ " or "- "
            local col = tc.type == "added" and COLORS.positive or COLORS.warning
            table.insert(lines, {
                text = "  " .. sign .. _colorize_text(tostring(tc.name)),
                color = col, font_size = 11, h = SMALL_LINE_H,
            })
        end
        for i = 1, math.min(#(cmp.stat_changes or {}), 10) do
            local sc = cmp.stat_changes[i]
            local col = sc.direction == "down" and COLORS.warning or COLORS.positive
            table.insert(lines, {
                text = string.format("    %s (%s)", _colorize_text(tostring(sc.label)), tostring(sc.delta)),
                color = col, font_size = 10, h = SMALL_LINE_H,
            })
        end
        table.insert(lines, { gap = GAP })
    end

    -- Diff mode indicator
    if diff_active and overlay then
        table.insert(lines, { sep = true })
        local diff = overlay.get_diff_result()
        if diff then
            local added = #(diff.added or {})
            local removed = #(diff.removed or {})
            table.insert(lines, {
                text = string.format("[<>] DIFF: +%d / -%d", added, removed),
                color = COLORS.warning, font_size = 14, h = LINE_H,
            })
        end
    end

    -- Selected talent block (appended at the very end, with icon)
    if selected_node then
        local nt = selected_node.talent
        local icon_path = _valid_icon(selected_node.icon)
        if icon_path == "" then
            icon_path = _valid_icon(nt and (nt.icon or nt.large_icon or nt.small_icon or nt.hud_icon))
        end
        -- Set up detail icon via talent_icon_container
        if icon_path ~= "" then
            widget.content.detail_icon = "content/ui/materials/frames/talents/talent_icon_container"
            widget.style.detail_icon.material_values.icon = icon_path
            widget.style.detail_icon.color = _apply_opacity({255, 255, 255, 220})
            widget.style.detail_icon.size = { 40, 40 }
            widget._detail_mode = true
        else
            widget.style.detail_icon.color = COLORS.hidden
            widget.style.detail_icon.size = { 0, 0 }
            widget.style.detail_icon.material_values.icon = ""
            widget._detail_mode = nil
        end

        local type_str = ""
        if nt then
            if nt.talent_type == "blitz" then type_str = " [BLITZ]"
            elseif nt.talent_type == "aura" then type_str = " [AURA]"
            elseif nt.talent_type == "keystone" then type_str = " [KEYSTONE]" end
        end
        local title = (selected_node.name or "?") .. type_str
        local desc = _sanitize_desc(selected_node.description) or "No description available"

        table.insert(lines, { sep = true })
        table.insert(lines, {
            text = "> " .. title,
            color = COLORS.synergy, font_size = 14, h = LINE_H,
            is_detail_title = true,
        })

        -- Show description as wrapped text lines matching the panel width, capped at
        -- a few lines so the panel height does not jump between talents. The full
        -- text is shown in the tooltip when hovering this block.
        local WRAP_W = 100
        local MAX_DESC_LINES = 3
        local desc_truncated = false
        local desc_line = ""
        local desc_count = 0
        for word in desc:gmatch("%S+") do
            if #desc_line + #word + 1 > WRAP_W then
                desc_count = desc_count + 1
                if desc_count >= MAX_DESC_LINES then
                    desc_truncated = true
                    break
                end
                if desc_line ~= "" then
                    table.insert(lines, {
                        text = "  " .. _colorize_text(desc_line),
                        color = COLORS.light_text, font_size = 10, h = SMALL_LINE_H,
                    })
                end
                desc_line = word
            else
                desc_line = desc_line == "" and word or (desc_line .. " " .. word)
            end
        end
        if desc_truncated then
            desc_line = desc_line .. " ..."
            table.insert(lines, {
                text = "  " .. _colorize_text(desc_line),
                color = COLORS.light_text, font_size = 10, h = SMALL_LINE_H,
            })
            widget._sttm_pinned_desc = desc
            widget._sttm_pinned_title = title
        elseif desc_line ~= "" then
            table.insert(lines, {
                text = "  " .. _colorize_text(desc_line),
                color = COLORS.light_text, font_size = 10, h = SMALL_LINE_H,
            })
        end

    else
        widget._detail_mode = nil
        widget.style.detail_icon.color = COLORS.hidden
        widget.style.detail_icon.size = { 0, 0 }
        widget.style.detail_icon.material_values.icon = ""
    end

    widget._sttm_search_active = false
    TalentOverlayWidget._apply_lines(widget, lines)
    dlog.write("update: rendered " .. tostring(#lines) .. " lines for " .. tostring(data.archetype))
end

function TalentOverlayWidget._apply_stat_columns(widget, stats, start_y, start_line_idx)
    if not stats then return 0, start_line_idx end
    local categories = categorize_stats(stats)
    -- Stat-row hover tooltip: map every DISPLAYED stat name (post merge) to the
    -- talent ids that contributed to it. The STTM statistics result carries the
    -- authoritative per-target source list in `stat_sources` (flat_stats entries
    -- hold only counts), so resolve from there; merged stats also collect the
    -- sources of each constituent target. Keys always match the column names
    -- emitted below.
    local stat_tids = stats.stat_sources or {}
    local function _id_list(stat_names)
        local out = {}
        for _, nm in ipairs(stat_names) do
            for _, v in ipairs(stat_tids[nm] or {}) do
                local dup = false
                for _, e in ipairs(out) do if e == v then dup = true; break end end
                if not dup then out[#out + 1] = v end
            end
        end
        return out
    end
    local ssrcs = {}
    for _, cat_name in ipairs(category_order) do
        for _, st in ipairs(categories[cat_name] or {}) do
            local names = { st.name }
            if st.merged_notes then
                for _, n in ipairs(st.merged_notes) do names[#names + 1] = n.name end
            end
            ssrcs[st.name] = _id_list(names)
        end
    end
    -- Fallback: keep the raw stat_sources map under its own keys so a hover on
    -- any uncategorized stat still resolves when possible.
    for k, v in pairs(stat_tids) do
        if not ssrcs[k] then ssrcs[k] = v end
    end
    widget._sttm_stat_sources = ssrcs
    widget._sttm_stat_rows = {}
    local stat_fs = math.min(_get_font_size(10), 16)
    widget._sttm_stat_start_y = start_y + LINE_H + 2
    widget._sttm_stat_row_h = stat_fs + 10
    local col_count = #category_order
    local col_w = math.floor((PANEL_W - PADDING * (col_count + 1)) / col_count)
    local col_x = {}
    for i = 1, col_count do
        col_x[i] = PADDING + (col_w + PADDING) * (i - 1)
    end
    widget._sttm_col_x = col_x
    widget._sttm_col_w = col_w
    local y = start_y
    local line_idx = start_line_idx or 0
    local max_col_h = 0

    -- Render headers first
    for col_i, cat_name in ipairs(category_order) do
        line_idx = line_idx + 1
        if line_idx <= MAX_LINES then
            local lid = string.format("line_%02d", line_idx)
            widget.content[lid] = string.upper(cat_name)
            widget.style[lid].text_color = _apply_opacity(category_colors[cat_name] or COLORS.neutral)
            widget.style[lid].font_type = _get_font()
            widget.style[lid].font_size = math.min(_get_font_size(13), 18)
            widget.style[lid].offset = { col_x[col_i], y, 2 }
            widget.style[lid].size = { col_w, LINE_H }
            widget.style[lid].text_horizontal_alignment = "center"
            widget.style[lid].text_vertical_alignment = "center"
        end
    end
    y = y + LINE_H + 2

    -- Prepare per-column stat rows
    local columns = {}
    local max_rows = 0
    for col_i, cat_name in ipairs(category_order) do
        local rows = {}
        local cat_stats = categories[cat_name] or {}
        for _, stat in ipairs(cat_stats) do
            local val_str = format_stat_value(stat)
            -- Merged-stat sums append " (name value%, ...)". That parenthetical
            -- is what made value strings wrap / clip ("+10% (10% Melee Crit
            -- Chance..."). Show only the clean headline value; the full
            -- breakdown is available on hover via _sttm_stat_full.
            widget._sttm_stat_full = widget._sttm_stat_full or {}
            widget._sttm_stat_full[stat.name] = val_str
            if stat.merged_notes and #stat.merged_notes > 0 then
                val_str = val_str:match("^(.-) %(") or val_str
            end
            table.insert(rows, { name = stat.name, value = val_str })
        end
        columns[col_i] = rows
        max_rows = math.max(max_rows, #rows)
    end

    local row_h = stat_fs + 10
    local name_ratio = 0.58
    local name_w = math.floor(col_w * name_ratio)
    local val_w = math.floor(col_w * (1 - name_ratio))
    local pad = 2
    for row = 1, max_rows do
        local row_lids = {}
        for col_i = 1, col_count do
            line_idx = line_idx + 1
            if line_idx <= MAX_LINES then
                local lid = string.format("line_%02d", line_idx)
                row_lids[col_i] = lid
                widget.content[lid] = ""
                widget.style[lid].text_color = COLORS.hidden
                widget.style[lid].font_type = _get_font()
                local vid = "val_" .. lid
                if widget.content[vid] ~= nil then
                    widget.content[vid] = ""
                    widget.style[vid].text_color = COLORS.hidden
                    widget.style[vid].font_type = _get_font()
                end
            end
        end
        for col_i, cat_name in ipairs(category_order) do
            local stat = columns[col_i][row]
            local lid = row_lids[col_i]
            if stat and lid then
                widget._sttm_stat_rows[row] = widget._sttm_stat_rows[row] or {}
                widget._sttm_stat_rows[row][col_i] = stat.name
                local label = STAT_LABELS[stat.name] or stat.name:gsub("_", " ")
                local max_chars = math.floor((name_w - pad) / math.max(6, stat_fs * 0.5))
                label = _truncate(label, max_chars)
                local name_col = _stat_name_color(stat.name)
                -- Selected stat (click toggled): checked-box marker + the same
                -- warm tint the synergy selection uses, so the pressed param is
                -- visible inside the calculator.
                local stat_selected = (widget._sttm_selected_stat == stat.name)
                widget.content[lid] = _color_tag(name_col) .. label .. "{#reset()}"
                if stat_selected then
                    widget.content[lid] = _color_tag(COLORS.synergy_selected) .. "▣ {#reset()}" .. _color_tag(name_col) .. label .. "{#reset()}"
                end
                widget.style[lid].text_color = _apply_opacity(stat_selected and COLORS.synergy_selected or COLORS.neutral)
                widget.style[lid].font_type = _get_font()
                widget.style[lid].font_size = stat_fs
                widget.style[lid].offset = { col_x[col_i], y, 2 }
                widget.style[lid].size = { name_w - pad, row_h }
                widget.style[lid].text_horizontal_alignment = "left"
                widget.style[lid].text_vertical_alignment = "center"
                -- The line_* passes default to word_wrap=true; the stat rows
                -- must NEVER wrap to a second line (that overflows row_h and
                -- overlaps the row below). Truncation above keeps labels in
                -- line, so hard-disable wrapping.
                widget.style[lid].word_wrap = false

                local vid = "val_" .. lid
                -- Long value strings (merged-notes sums) must clip to the value
                -- column instead of wrapping onto the next line.
                local vmax = math.floor((val_w - pad) / math.max(6, stat_fs * 0.5))
                widget.content[vid] = _truncate(stat.value, vmax)
                widget.style[vid].text_color = _apply_opacity(COLORS.value)
                widget.style[vid].font_type = _get_font()
                widget.style[vid].font_size = stat_fs
                widget.style[vid].offset = { col_x[col_i] + name_w, y, 2 }
                widget.style[vid].size = { val_w, row_h }
                widget.style[vid].text_horizontal_alignment = "right"
                widget.style[vid].text_vertical_alignment = "center"
                widget.style[vid].word_wrap = false
            end
        end
        y = y + row_h
    end

    return (y - start_y) + GAP, line_idx
end

local function _unhide_buttons(widget, compact)
    if not widget or not widget.style then return end
    -- Restore the button visuals that _show_waiting hid (colors only; the
    -- per-frame layout code re-positions and re-sizes the buttons).
    local def_btn = {
        minimize_btn       = { { 200, 60, 60, 20 }, COLORS.header },
        search_clear_btn   = { { 120, 180, 80, 80 }, { 255, 220, 140, 140 } },
        resize_down        = { { 180, 60, 60, 60 }, COLORS.header },
        resize_up          = { { 180, 60, 60, 60 }, COLORS.header },
        resize_reset       = { { 180, 60, 60, 60 }, COLORS.header },
    }
    for nm, pair in pairs(def_btn) do
        if not (compact and nm == "search_clear_btn") then
            local s = widget.style[nm]
            if s then
                s.color = { pair[1][1], pair[1][2], pair[1][3], pair[1][4] }
                s.size = { 28, 28 }
            end
            local lbl = widget.style[nm .. "_label"]
            if lbl then
                lbl.text_color = { pair[2][1], pair[2][2], pair[2][3], pair[2][4] }
                lbl.size = { 28, 28 }
            end
            if widget.content[nm .. "_label"] == "" then
                widget.content[nm .. "_label"] = "X"
            end
        end
    end
end

function TalentOverlayWidget._apply_lines(widget, lines)
    local left_pad = PADDING
    local y = PADDING
    local line_idx = 0
    local sep_idx = 0
    local last_content_y = PADDING

    _unhide_buttons(widget, false)

    for i = 1, MAX_LINES do
        local vid = string.format("val_line_%02d", i)
        if widget.content[vid] ~= nil then
            widget.content[vid] = ""
            widget.style[vid].text_color = COLORS.hidden
        end
    end
    widget._sttm_results_start_y = nil
    widget._sttm_results_row_h = nil
    widget._sttm_result_rows = {}
    widget._sttm_synergy_start_y = nil
    widget._sttm_synergy_row_h = nil
    widget._sttm_synergy_count = 0
    widget._sttm_synergy_sources = {}
    widget._sttm_synergy_info = {}
    widget._sttm_synergy_rects = {}
    widget._sttm_hovered_synergy = widget._sttm_hovered_synergy or nil
    widget._sttm_pinned_title_y = nil
    widget._sttm_patch_badge_rect = nil
    widget._sttm_patch_seen_rect = nil

    for _, entry in ipairs(lines) do
        if entry.columns then
            local col_h, next_idx = TalentOverlayWidget._apply_stat_columns(widget, entry.stats, y, line_idx)
            y = y + col_h
            line_idx = next_idx
            last_content_y = y
        elseif entry.search_columns then
            local sc = entry
            local row_h = sc.h or SMALL_LINE_H
            for r = 1, sc.rows_per_col do
                local row = sc.grid[r]
                if not row then break end
                for c = 1, sc.cols do
                    local cell = row[c]
                    if cell then
                        line_idx = line_idx + 1
                        if line_idx > MAX_LINES then break end
                        local lid = string.format("line_%02d", line_idx)
                        local cxo = sc.col_x[c]
                        local fs, h, text, color, font_t
                        if cell.header then
                            fs = _get_font_size(cell.header_fs or 9)
                            h = row_h
                            if h < fs + 10 then h = fs + 10 end
                            text = cell.header
                            color = COLORS.subheader
                            font_t = cell.header_font or _get_font()
                        else
                            fs = _get_font_size(12)
                            h = row_h
                            text = cell.text
                            color = COLORS.neutral
                            font_t = _get_font()
                        end
                        widget.content[lid] = text
                        widget.style[lid].text_color = _apply_opacity(color)
                        widget.style[lid].font_type = font_t
                        widget.style[lid].font_size = fs
                        widget.style[lid].offset = { cxo, y, 2 }
                        widget.style[lid].size = { sc.col_w, h }
                        widget.style[lid].text_horizontal_alignment = "left"
                        widget.style[lid].text_vertical_alignment = "center"
                        widget.style[lid].word_wrap = false
                        if cell.result_index then
                            if not widget._sttm_results_start_y then
                                widget._sttm_results_start_y = y
                                widget._sttm_results_row_h = row_h
                            end
                            widget._sttm_result_rows[#widget._sttm_result_rows + 1] = {
                                y0 = y,
                                y1 = y + row_h,
                                x0 = cxo,
                                x1 = cxo + sc.col_w,
                                idx = cell.result_index,
                            }
                        end
                    end
                end
                y = y + row_h
                last_content_y = y
            end
            if sc.total > sc.shown then
                line_idx = line_idx + 1
                if line_idx <= MAX_LINES then
                    local lid = string.format("line_%02d", line_idx)
                    widget.content[lid] = "  ... and " .. tostring(sc.total - sc.shown) .. " more"
                    widget.style[lid].text_color = _apply_opacity(COLORS.neutral)
                    widget.style[lid].font_type = _get_font()
                    widget.style[lid].font_size = _get_font_size(12)
                    widget.style[lid].offset = { PADDING, y, 2 }
                    widget.style[lid].size = { PANEL_W - PADDING * 2, row_h }
                    widget.style[lid].text_horizontal_alignment = "left"
                    widget.style[lid].text_vertical_alignment = "center"
                    y = y + row_h
                    last_content_y = y
                end
            end
        elseif entry.sep then
            sep_idx = sep_idx + 1
            local sid = string.format("sep_%d", sep_idx)
            widget.content[sid] = ""
            widget.style[sid].color = COLORS.border
            widget.style[sid].offset = { PADDING, y, 1 }
            y = y + SEP_H + GAP
        elseif entry.gap then
            y = y + entry.gap
        else
            line_idx = line_idx + 1
            if line_idx > MAX_LINES then break end

            local lid = string.format("line_%02d", line_idx)
            local h = entry.h or LINE_H
            -- Prevent overlap: line height must exceed the rendered font size
            -- even when the user raises the global font_size setting.
            local fs = _get_font_size(entry.font_size or 14)
            if h < fs + 10 then h = fs + 10 end

            if entry.synergy_index then
                if not widget._sttm_synergy_start_y then
                    widget._sttm_synergy_start_y = y
                    widget._sttm_synergy_row_h = h
                end
                widget._sttm_synergy_sources[entry.synergy_index] = entry.synergy_sources
                widget._sttm_synergy_info[entry.synergy_index] = entry.synergy_info
                widget._sttm_synergy_rects[entry.synergy_index] = { y = y, h = h }
                if dlog then
                    dlog.write(string.format("[RENDER-SYN] idx=%d color={%d,%d,%d,%d} y=%d start_y=%s",
                        entry.synergy_index,
                        entry.color and entry.color[1] or -1,
                        entry.color and entry.color[2] or -1,
                        entry.color and entry.color[3] or -1,
                        entry.color and entry.color[4] or -1,
                        y, tostring(widget._sttm_synergy_start_y ~= nil)))
                end
                widget._sttm_synergy_count = (widget._sttm_synergy_count or 0) + 1
                -- Position this synergy's hover hotspot ON TOP of its text line so the
                -- cursor hit-test (talent_tree_hooks) matches the visible row exactly.
                local hid = string.format("syn_hover_%02d", entry.synergy_index)
                local hst = widget.style[hid]
                if hst then
                    hst.offset = { PADDING, y - 2, 9 }
                    hst.size = { PANEL_W - PADDING * 2, h + 4 }
                end
            end

            if entry.is_detail_title then
                widget._sttm_pinned_title_y = y
            end

            if entry.patch_badge then
                widget._sttm_patch_badge_rect = { y0 = y, y1 = y + h }
            end
            if entry.patch_mark_seen then
                widget._sttm_patch_seen_rect = { y0 = y, y1 = y + h }
            end

            local line_color = entry.color or COLORS.neutral
            local line_text = entry.text or ""
            if entry.synergy_index then
                -- Selected synergy (click toggled): a checked-box marker + a
                -- brighter warm tint. The hover marker stays independent.
                if widget._sttm_highlighted_synergy == entry.synergy_index then
                    line_text = "▣ " .. line_text
                    line_color = COLORS.synergy_selected
                end
                if widget._sttm_hovered_synergy == entry.synergy_index
                    and widget._sttm_synergy_rects[entry.synergy_index] then
                    -- Keep the line colored on hover too (only a marker is added).
                    line_text = line_text .. "  ◀"
                end
            end

            widget.content[lid] = line_text
            widget.style[lid].text_color = _apply_opacity(line_color)
            widget.style[lid].font_type = entry.font_type or _get_font()
            widget.style[lid].font_size = _get_font_size(entry.font_size or 14)
            widget.style[lid].offset = { left_pad, y, 2 }
            widget.style[lid].size = { PANEL_W - left_pad * 2, h }
            widget.style[lid].text_horizontal_alignment = "left"
            widget.style[lid].text_vertical_alignment = "center"
            y = y + h
            last_content_y = y
        end
    end

    -- Synergy + stat hover tooltips are computed in integration/talent_tree_hooks.lua
    -- (cursor-based), which sets widget._sttm_tooltip directly each frame.

    -- Pinned talent block spans from its title line down to the last content line.
    if widget._sttm_pinned_title_y then
        widget._sttm_pinned_rect = { y0 = widget._sttm_pinned_title_y, y1 = last_content_y }
    end

    local panel_h = last_content_y + PADDING

    for i = line_idx + 1, MAX_LINES do
        local lid = string.format("line_%02d", i)
        widget.content[lid] = ""
        widget.style[lid].text_color = COLORS.hidden
    end

    for i = sep_idx + 1, 4 do
        local sid = string.format("sep_%d", i)
        widget.content[sid] = ""
        widget.style[sid].color = COLORS.hidden
    end

    -- Minimize button (top-right corner)
    local close_sz = 28
    local close_x = PANEL_W - close_sz - 4
    widget.style.minimize_btn.offset = { close_x, 4, 6 }
    widget.style.minimize_btn.size = { close_sz, close_sz }
    if not widget.content.minimize_btn or not widget.content.minimize_btn.hotspot then
        widget.content.minimize_btn = { hotspot = {} }
    end
    widget.style.minimize_btn_label.offset = { close_x, 4, 7 }
    widget.style.minimize_btn_label.size = { close_sz, close_sz }
    widget.content.minimize_btn_label = "_"

    -- Search clear / selection clear button (X) -- next to search field
    local sc_sz = 24
    local sc_x = PADDING + 360 + 4
    widget.style.search_clear_btn.offset = { sc_x, 3, 8 }
    widget.style.search_clear_btn.size = { sc_sz, sc_sz }
    widget.style.search_clear_btn.color = { 200, 60, 60, 40 }
    if not widget.content.search_clear_btn or not widget.content.search_clear_btn.hotspot then
        widget.content.search_clear_btn = { hotspot = {} }
    end
    widget.style.search_clear_btn_label.offset = { sc_x, 3, 9 }
    widget.style.search_clear_btn_label.size = { sc_sz, sc_sz }
    widget.style.search_clear_btn_label.text_color = { 255, 220, 140, 140 }
    widget.content.search_clear_btn_label = "X"

    -- Tooltip line at very bottom of panel (built by talent_tree_hooks).
    -- While a synergy row is hovered its source hitlist is rendered as inline
    -- panel lines, so the text tooltip is suppressed to avoid duplication.
    local tooltip = (not widget._sttm_hovered_synergy) and (widget._sttm_tooltip or "") or ""
    widget.content.tooltip_line = tooltip
    local icon_offset_x = PADDING
    local stat_icons = widget._sttm_stat_icons
    local stat_n = (type(stat_icons) == "table") and #stat_icons or 0
    if stat_n > 0 then
        -- Kill any stale single hover icon so it never flickers beside the list.
        widget._sttm_hover_icon_active = nil
        widget.style.hover_icon.color = COLORS.hidden
        widget.style.hover_icon.size = { 0, 0 }
        widget.style.hover_icon.material_values.icon = ""
        -- A stat tooltip replaces the pinned-talent text; hide the pinned
        -- talent's icon too so it cannot bleed into the stat tooltip (update()
        -- re-initializes detail_icon every frame, so this is safe to re-apply).
        widget.style.detail_icon.color = COLORS.hidden
        widget.style.detail_icon.size = { 0, 0 }
        widget.style.detail_icon.material_values.icon = ""
    end
    -- Show hover_icon (from hover) or detail_icon (from click) at bottom-left,
    -- next to the tooltip text. Positioned unconditionally so a pinned talent's
    -- icon stays visible even when there is no text tooltip (the icon would
    -- otherwise keep a stale {0,0} offset and render at the top of the panel).
    local icon_extend = 0
    local stat_slot = 28
    if stat_n > 0 then
        icon_offset_x = PADDING + stat_slot
    elseif widget._sttm_hover_icon_active and widget.style.hover_icon.size[1] > 0 then
        local ico_sz = 32
        widget.style.hover_icon.offset = { PADDING, panel_h, 10 }
        widget.style.hover_icon.size = { ico_sz, ico_sz }
        icon_offset_x = PADDING + ico_sz + 4
        icon_extend = ico_sz + 4
    elseif widget._detail_mode and widget.style.detail_icon.size[1] > 0 then
        local ico_sz = widget.style.detail_icon.size[2] or 40
        widget.style.detail_icon.offset = { PADDING, panel_h, 10 }
        icon_offset_x = PADDING + ico_sz + 4
        icon_extend = ico_sz + 4
    end
    if tooltip ~= "" then
        local tip_lines = 1
        for _ in tooltip:gmatch("\n") do tip_lines = tip_lines + 1 end
        local fs = _get_font_size(10)
        -- Height scales with actual font size; no word_wrap so each \n = one visual line
        local lh = math.max(fs + 8, SMALL_LINE_H)
        local tip_h = tip_lines * lh
        widget.style.tooltip_line.word_wrap = false
        widget.style.tooltip_line.text_color = { 255, 255, 255, 220 }
        widget.style.tooltip_line.font_type = _get_font()
        widget.style.tooltip_line.font_size = fs
        widget.style.tooltip_line.offset = { icon_offset_x, panel_h, 11 }
        widget.style.tooltip_line.size = { PANEL_W - icon_offset_x - PADDING, tip_h }
        -- Inline stat-hover icons: source i's icon sits on the same line as its
        -- " - name" row (the first tooltip line is the header, so name i is line
        -- i+1). Icons whose source could not be resolved stay hidden; the list
        -- is kept 1:1 with the sources so each icon lands on the right name.
        -- Icon size is bigger than the line box on purpose: the vertical
        -- spacing (lh) is untouched so no line shifts while the icons read
        -- clearly.
        local isz = 24
        for i = 1, MAX_SYN_ICONS do
            local iid = string.format("syn_icon_%02d", i)
            local st = widget.style[iid]
            if st then
                local ic = (i <= stat_n) and tostring(stat_icons[i]) or ""
                if ic ~= "" and i < tip_lines then
                    st.offset = { PADDING + 2, panel_h + i * lh + (lh - isz) / 2, 10 }
                    st.size = { isz, isz }
                    st.color = { 255, 255, 255, 255 }
                    st.material_values.icon = ic
                else
                    st.size = { 0, 0 }
                    st.color = COLORS.hidden
                    st.material_values.icon = ""
                end
            end
        end
        panel_h = panel_h + math.max(tip_h, icon_extend)
        dlog.write("[TIP] lines=" .. tostring(tip_lines) .. " fs=" .. tostring(fs) .. " h=" .. tostring(tip_h) .. " len=" .. tostring(#tooltip))
    else
        -- No text tooltip: keep a shown icon (pinned talent) visible and reserve
        -- its height so the button row below never overlaps it.
        if not widget._sttm_hover_icon_active and not (widget._detail_mode and widget.style.detail_icon.size[1] > 0) then
            widget.style.hover_icon.color = COLORS.hidden
            widget.style.hover_icon.size = { 0, 0 }
            widget.style.hover_icon.material_values.icon = ""
            widget._sttm_hover_icon_active = nil
        end
        -- Hide any stale per-talent icons (their tooltip is gone).
        for i = 1, MAX_SYN_ICONS do
            local iid = string.format("syn_icon_%02d", i)
            local st = widget.style[iid]
            if st then
                st.size = { 0, 0 }
                st.color = COLORS.hidden
                st.material_values.icon = ""
            end
        end
        panel_h = panel_h + icon_extend
        widget.style.tooltip_line.word_wrap = true  -- restore default
        widget.style.tooltip_line.text_color = COLORS.hidden
    end

    -- Per-talent stat/tooltip icons are positioned above; nothing to do here.

    -- Button row at very bottom: "Tree Resize: [-] [+] [Reset]"
    -- Positioned AFTER icon row and tooltip so it never overlaps them.
    local btn_w = 55
    local btn_h = 26
    local btn_gap = 4
    local label_w = 100
    local start_x = PADDING + label_w + 4
    local btn_y = panel_h + 6

    line_idx = line_idx + 1
    if line_idx <= MAX_LINES then
        local lid = string.format("line_%02d", line_idx)
        widget.content[lid] = "Tree Resize:"
        widget.style[lid].text_color = _apply_opacity(COLORS.subheader)
        widget.style[lid].font_type = _get_font()
        widget.style[lid].font_size = 12
        widget.style[lid].offset = { PADDING, btn_y, 2 }
        widget.style[lid].size = { label_w, btn_h }
        widget.style[lid].text_horizontal_alignment = "left"
        widget.style[lid].text_vertical_alignment = "center"
    end

    for i, name in ipairs({ "resize_down", "resize_up", "resize_reset" }) do
        local x = start_x + (i - 1) * (btn_w + btn_gap)
        widget.style[name].offset = { x, btn_y, 4 }
        widget.style[name].size = { btn_w, btn_h }
        if not widget.content[name] or not widget.content[name].hotspot then
            widget.content[name] = { hotspot = {} }
        end
        local labels = { "[-]", "[+]", "[R]" }
        widget.style[name .. "_label"].offset = { x, btn_y, 5 }
        widget.style[name .. "_label"].size = { btn_w, btn_h }
        widget.content[name .. "_label"] = labels[i]
    end
    panel_h = btn_y + btn_h + PADDING

    widget.style.bg.color = _panel_bg_color()
    widget.style.bg.size = { PANEL_W, panel_h }
    widget.style.border_top.size = { PANEL_W, 1 }
    widget.style.border_bottom.offset = { 0, panel_h - 1, 0 }
    widget.style.border_bottom.size = { PANEL_W, 1 }
    widget.style.border_left.size = { 1, panel_h }
    widget.style.border_right.offset = { PANEL_W - 1, 0, 0 }
    widget.style.border_right.size = { 1, panel_h }
end

function TalentOverlayWidget._show_waiting(widget, sttm)
    if not widget then return end
    widget._sttm_waiting = true

    for i = 1, MAX_LINES do
        local lid = string.format("line_%02d", i)
        widget.content[lid] = ""
        widget.style[lid].text_color = COLORS.hidden
        local vid = "val_" .. lid
        if widget.content[vid] ~= nil then
            widget.content[vid] = ""
            widget.style[vid].text_color = COLORS.hidden
        end
    end
    for i = 1, 4 do
        local sid = string.format("sep_%d", i)
        widget.content[sid] = ""
        widget.style[sid].color = COLORS.hidden
    end

    -- NO pseudo-debug placeholder: the whole panel stays invisible until real
    -- build data is ready, so the grey rectangle never flashes on entry or on
    -- tab switch. `_sttm_waiting` remains true so _maybe_update_overlay keeps
    -- polling; the moment data arrives, update() renders the real content.
    widget.style.bg.color = COLORS.hidden
    widget.style.bg.size = { 0, 0 }
    for _, b in ipairs({ "border_top", "border_bottom", "border_left", "border_right" }) do
        local s = widget.style[b]
        if s then s.offset = { 0, 0, 0 }; s.size = { 0, 0 } end
    end
    for _, nm in ipairs({ "minimize_btn", "search_clear_btn", "resize_down", "resize_up", "resize_reset", "hover_icon", "detail_icon" }) do
        local s = widget.style[nm]
        if s then s.color = COLORS.hidden; s.size = { 0, 0 } end
        local lbl = widget.style[nm .. "_label"]
        if lbl then lbl.text_color = COLORS.hidden; lbl.size = { 0, 0 } end
        if widget.content[nm .. "_label"] then widget.content[nm .. "_label"] = "" end
    end

    dlog.write("_show_waiting: invisible (no grey placeholder), sttm=" .. tostring(sttm))
end

function TalentOverlayWidget._apply_compact(widget, data)
    _unhide_buttons(widget, true)
    for i = 1, MAX_LINES do
        local lid = string.format("line_%02d", i)
        widget.content[lid] = ""
        widget.style[lid].text_color = COLORS.hidden
        local vid = "val_" .. lid
        if widget.content[vid] ~= nil then
            widget.content[vid] = ""
            widget.style[vid].text_color = COLORS.hidden
        end
    end
    for i = 1, 4 do
        local sid = string.format("sep_%d", i)
        widget.content[sid] = ""
        widget.style[sid].color = COLORS.hidden
    end

    widget.style.detail_icon.color = COLORS.hidden
    widget.style.detail_icon.size = { 0, 0 }

    widget.content.line_01 = string.format("%s | %d talents", string.upper(data.archetype or "?"), #(data.talent_ids or {}))
    widget.style.line_01.text_color = _apply_opacity(COLORS.header)
    widget.style.line_01.font_type = _get_font()
    widget.style.line_01.font_size = _get_font_size(14)
    widget.style.line_01.offset = { PADDING, PADDING, 2 }
    widget.style.line_01.size = { PANEL_W - PADDING * 2, LINE_H }
    widget.style.line_01.text_horizontal_alignment = "left"
    widget.style.line_01.text_vertical_alignment = "center"

    local compact_h = PADDING + LINE_H + 30 + PADDING

    local close_sz = 28
    local close_x = PANEL_W - close_sz - 4
    widget.style.minimize_btn.offset = { close_x, 4, 6 }
    widget.style.minimize_btn.size = { close_sz, close_sz }
    if not widget.content.minimize_btn or not widget.content.minimize_btn.hotspot then
        widget.content.minimize_btn = { hotspot = {} }
    end
    widget.style.minimize_btn_label.offset = { close_x, 4, 7 }
    widget.style.minimize_btn_label.size = { close_sz, close_sz }
    widget.content.minimize_btn_label = "^"

    local btn_w = 55
    local btn_h = 26
    local btn_gap = 4
    local label_w = 100
    local btn_start_x = PADDING + label_w + 4
    local btn_y = PADDING + LINE_H + 2

    for i, name in ipairs({ "resize_down", "resize_up", "resize_reset" }) do
        local x = btn_start_x + (i - 1) * (btn_w + btn_gap)
        widget.style[name].offset = { x, btn_y, 4 }
        widget.style[name].size = { btn_w, btn_h }
        if not widget.content[name] or not widget.content[name].hotspot then
            widget.content[name] = { hotspot = {} }
        end
        local labels = { "[-]", "[+]", "[R]" }
        widget.style[name .. "_label"].offset = { x, btn_y, 5 }
        widget.style[name .. "_label"].size = { btn_w, btn_h }
        widget.content[name .. "_label"] = labels[i]
    end
    compact_h = btn_y + btn_h + PADDING

    widget.style.bg.color = _panel_bg_color()
    widget.style.bg.size = { PANEL_W, compact_h }
    widget.style.border_top.size = { PANEL_W, 1 }
    widget.style.border_bottom.offset = { 0, compact_h - 1, 0 }
    widget.style.border_bottom.size = { PANEL_W, 1 }
    widget.style.border_left.size = { 1, compact_h }
    widget.style.border_right.offset = { PANEL_W - 1, 0, 0 }
    widget.style.border_right.size = { 1, compact_h }
end

TalentOverlayWidget.STAT_LABELS = STAT_LABELS
TalentOverlayWidget.colorize_text = _colorize_text
TalentOverlayWidget.source_snippet = source_snippet
TalentOverlayWidget.color_for_stat = _stat_color

-- Strip Enhanced-Descriptions {#color(...)}/#reset() markup so a whole string
-- can be re-colored uniformly (synergy tooltip descriptions must NOT keep the
-- per-word ED colors, e.g. "damage" red inside "Toughness damage reduction").
local function _strip_ed_tags(s)
    return (tostring(s or ""):gsub("{#[^}]*}", ""))
end

function TalentOverlayWidget.uniform_colorize(text, stat_name)
    local t = _strip_ed_tags(text)
    if t == "" then return "" end
    return _color_tag(_synergy_stat_color(stat_name)) .. t .. "{#reset()}"
end

return TalentOverlayWidget
