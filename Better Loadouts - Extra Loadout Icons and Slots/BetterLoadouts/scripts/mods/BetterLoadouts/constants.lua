-- File: scripts/mods/BetterLoadouts/constants.lua
local mod = get_mod("BetterLoadouts")
if not mod then
    return
end

mod.BL = mod.BL or {}

-- ---------------------------------------------------------------------------
-- Version / misc
-- ---------------------------------------------------------------------------
mod.BL.VERSION = "1.8.0"

-- Trait/blessing master-item fields to check (in order) when resolving icons.
mod.BL.ICON_FIELDS = {
    "hud_icon",
    "display_icon_material",
    "icon",
    "small_icon",
    "texture",
}

-- Extra Unicode (Private Use) code points available for preset icons.
mod.BL.UNICODE_EXTRA_CODES = {
    0xE053, 0xE000, 0xE001, 0xE002, 0xE003,
    0xE004, 0xE005, 0xE006, 0xE007, 0xE01F,
    0xE021, 0xE026, 0xE029, 0xE02E, 0xE041,
    0xE042, 0xE045, 0xE046, 0xE049, 0xE04D,
    0xE04F, 0xE051, 0xE107, 0xE108, 0xE109,
    0xE10A, 0xE010, 0xE011, 0xE012, 0xE013,
    0xE014, 0xE015, 0xE016, 0xE017, 0xE018,
    0xE019,
}

-- Default extra material icons to append after the 25 vanilla preset icons.
mod.BL.DEFAULT_CUSTOM_ICON_PATHS = {
    "content/ui/materials/icons/item_types/ranged_weapons",
    "content/ui/materials/icons/circumstances/assault_01",
    "content/ui/materials/icons/item_types/weapons",
    "content/ui/materials/icons/item_types/melee_weapons",
    "content/ui/materials/hud/interactions/icons/grenade",
    "content/ui/materials/icons/circumstances/hunting_grounds_01",
    "content/ui/materials/icons/circumstances/ventilation_purge_01",
    "content/ui/materials/icons/circumstances/nurgle_manifestation_01",
    "content/ui/materials/icons/pocketables/hud/scripture",
    "content/ui/materials/icons/pocketables/hud/corrupted_auspex_scanner",
    "content/ui/materials/hud/interactions/icons/barber",
    "content/ui/materials/hud/interactions/icons/forge",
    "content/ui/materials/hud/interactions/icons/mission_board",
    "content/ui/materials/icons/throwables/hud/missile_launcher",
    "content/ui/materials/icons/pocketables/hud/syringe_power",
    "content/ui/materials/hud/interactions/icons/expeditions",
    "content/ui/materials/hud/interactions/icons/valkyrie_payload",
    "content/ui/materials/hud/interactions/icons/artillery_strike",
    "content/ui/materials/hud/interactions/icons/big_fn_grenade",
    "content/ui/materials/hud/interactions/icons/valkyrie_hover",
    "content/ui/materials/hud/interactions/icons/landmine_fire",
    "content/ui/materials/hud/interactions/icons/landmine_shock",
    "content/ui/materials/hud/interactions/icons/time_syringe",
    "content/ui/materials/hud/interactions/icons/barrel_explosive",
    "content/ui/materials/backgrounds/scanner/scanner_decoration_skull",
    "content/ui/materials/hud/interactions/icons/expeditions_death",
    "content/ui/materials/hud/interactions/icons/help",
    "content/ui/materials/icons/weapons/actions/ads",
    "content/ui/materials/icons/weapons/actions/flashlight",
}

mod.BL.TEXT_ICON_FONT_TYPE = "itc_novarese_bold"
mod.BL.TEXT_ICON_FONT_SIZE = 27
mod.BL.TEXT_PRESET_ICONS = {
    -- yes, you can add your initials or other little text strings here
    -- they will be added to the "icon" pool
    { key = "text:I",    text = "I" },
    { key = "text:II",   text = "II" },
    { key = "text:III",  text = "III" },
    { key = "text:IV",   text = "IV" },
    { key = "text:V",    text = "V" },
    { key = "text:VI",   text = "VI" },
    { key = "text:VII",  text = "VII" },
    { key = "text:VIII", text = "VIII" },
    { key = "text:IX",   text = "IX" },
    { key = "text:X",    text = "X" },
}

mod.BL.PRESET_CLIPBOARD_CATEGORIES = {
    { key = "wargear",   localization_key = "loc_input_legend_inventory" },
    { key = "cosmetics", localization_key = "loc_inventory_weapon_button_cosmetics" },
    { key = "talents",   localization_key = "loc_talent_view_display_name" },
}

mod.BL.PRESET_CLIPBOARD_COPY_GLYPH = "" -- U+E070
mod.BL.PRESET_CLIPBOARD_APPLY_GLYPH = "" -- U+E001

mod.BL.WARGEAR_SLOT_IDS = {
    "slot_primary",
    "slot_secondary",
    "slot_pocketable",
    "slot_pocketable_small",
    "slot_device",
    "slot_combat_ability",
    "slot_grenade_ability",
    "slot_attachment_1",
    "slot_attachment_2",
    "slot_attachment_3",
}

mod.BL.COSMETIC_SLOT_IDS = {
    "slot_gear_head",
    "slot_gear_upperbody",
    "slot_gear_lowerbody",
    "slot_gear_extra_cosmetic",
    "slot_companion_gear_full",
    "slot_weapon_skin",
    "slot_insignia",
    "slot_portrait_frame",
    "slot_character_title",
    "slot_trinket_1",
    "slot_animation_emote_1",
    "slot_animation_emote_2",
    "slot_animation_emote_3",
    "slot_animation_emote_4",
    "slot_animation_emote_5",
    "slot_animation_end_of_round",
}

-- ---------------------------------------------------------------------------
-- Layout helpers
-- ---------------------------------------------------------------------------
local function _compact_layout(rows_per_col, max_columns)
    return {
        BAR_TOP_X = 0,
        BAR_TOP_Y = 50,
        BUTTON_WIDTH = 29,
        BUTTON_HEIGHT = 43,
        BUTTON_GAP = 0,
        TOP_PAD = 23,
        BOTTOM_PAD = 20,
        COLUMN_GAP = 0,
        ROWS_PER_COL = rows_per_col,
        MAX_COLUMNS = max_columns,
        SAFE_GAP = 40, -- tooltip horizontal gap from the bar
    }
end

local function _wide_roomy_layout(rows_per_col, max_columns)
    return {
        BAR_TOP_X = -10,
        BAR_TOP_Y = 90,
        BUTTON_WIDTH = 36,
        BUTTON_HEIGHT = 50,
        BUTTON_GAP = 0,
        TOP_PAD = 34,
        BOTTOM_PAD = 28,
        COLUMN_GAP = 4,
        ROWS_PER_COL = rows_per_col,
        MAX_COLUMNS = max_columns,
        SAFE_GAP = 40, -- tooltip horizontal gap from the bar
    }
end

-- Returns the layout constants table for a given preset cap.
-- Call as: local L = mod.BL.layout_for_limit(mod.preset_limit)
function mod.BL.layout_for_limit(limit)
    if limit == 300 then
        -- Compact grid: 15 columns * 20 rows = 300
        return _compact_layout(20, 15)
    elseif limit == 240 then
        -- Ultra-wide compact bar: 80 columns * 3 rows = 240
        return _compact_layout(3, 80)
    elseif limit == 200 then
        -- Compact grid: 10 columns * 20 rows = 200
        return _compact_layout(20, 10)
    elseif limit == 160 then
        -- Ultra-wide compact bar: 80 columns * 2 rows = 160
        return _compact_layout(2, 80)
    elseif limit == 60 then
        -- Wide bar: 30 columns * 2 rows = 60, with roomier spacing than compact mode
        return _wide_roomy_layout(2, 30)
    elseif limit == 30 then
        -- Single wide row: 30 columns * 1 row = 30
        return _wide_roomy_layout(1, 30)
    end

    -- Classic vertical bar: 2 columns * 14 rows = 28
    return {
        BAR_TOP_X = -10,
        BAR_TOP_Y = 114,
        BUTTON_WIDTH = 44,
        BUTTON_HEIGHT = 58,
        BUTTON_GAP = 0,
        TOP_PAD = 48,
        BOTTOM_PAD = 45,
        COLUMN_GAP = 12,
        ROWS_PER_COL = 14,
        MAX_COLUMNS = 2,
        SAFE_GAP = 40,
    }
end

function mod.BL.layout()
    return mod.BL.layout_for_limit(mod.preset_limit or 28)
end


