--[[
    SynergyDetector — independent, self-contained synergy core for STTM.

    RULE (see Synergy_table.md):
      * A synergy row exists ONLY if >=2 talents grant THE SAME
        bonus to one characteristic.
      * Value = MAXIMUM HYPOTHETICAL: all conditions met,
        max stacks / ability activation accounted for.
      * Each talent contributes its MAX contribution to the characteristic, then
        contributions from DIFFERENT talents are SUMMED.
      * Flat absolute bonuses are PASSIVES, NOT synergies -> excluded.
      * Fully independent of StatCalculator (does not import it, does not read
        stats.potential).

    OUTPUT: one row per characteristic with >=2 sources:
        "N talents stack <Stat>: +X%"
    Tooltip (on a talent): icon + name + short condition + specific max bonus.
]]

local SynergyDetector = {}
local mod = get_mod("smart_talent_tree_manager")

local StatModel = (function() local ok, r = pcall(mod.io_dofile, mod, "smart_talent_tree_manager/scripts/mods/smart_talent_tree_manager/core/stat_model"); return ok and r or {} end)()
local TalentRegistry = (function() local ok, r = pcall(mod.io_dofile, mod, "smart_talent_tree_manager/scripts/mods/smart_talent_tree_manager/core/talent_registry"); return ok and r or {} end)()
local TalentParser = (function() local ok, r = pcall(mod.io_dofile, mod, "smart_talent_tree_manager/scripts/mods/smart_talent_tree_manager/core/talent_parser"); return ok and r or {} end)()
local DebugFileLog = (function() local ok, r = pcall(mod.io_dofile, mod, "smart_talent_tree_manager/scripts/mods/smart_talent_tree_manager/utils/debug_file_log"); return ok and r or { write = function() end } end)()

-- BuffTemplates: the same table the calculator uses. We try to load it
-- ourselves, but the main module injects an already-working reference via
-- set_buff_templates() (an independent require at module load can fail, even
-- though the calculator's require succeeds — hence "synergies not counted").
local BuffTemplates = nil
local function _load_buff_templates()
    if BuffTemplates then return end
    local ok, bt = pcall(require, "scripts/settings/buff/buff_templates")
    if ok and type(bt) == "table" then BuffTemplates = bt; return end
    local ok2, obt = pcall(function() return mod:original_require("scripts/settings/buff/buff_templates") end)
    if ok2 and type(obt) == "table" then BuffTemplates = obt; return end
    local g = rawget(_G, "BuffTemplates")
    if type(g) == "table" then BuffTemplates = g end
end
_load_buff_templates()
function SynergyDetector.set_buff_templates(bt)
    if type(bt) == "table" then BuffTemplates = bt end
end

-- TalentLayoutParser: the game's own talent tooltip formatter. Used as the
-- DISPLAY authority in localize_desc (handles find_value, damage profiles,
-- per-index and multi-line descriptions). Loaded lazily and non-fatally.
local TalentLayoutParser = nil
local function _load_talent_layout_parser()
    if TalentLayoutParser then return true end
    local ok, p = pcall(require, "scripts/ui/views/talent_builder_view/utilities/talent_layout_parser")
    if ok and type(p) == "table" then TalentLayoutParser = p; return true end
    local ok2, op = pcall(function() return mod:original_require("scripts/ui/views/talent_builder_view/utilities/talent_layout_parser") end)
    if ok2 and type(op) == "table" then TalentLayoutParser = op; return true end
    return false
end

-- ═══════════════════════════════════════════════════════════════════════════
-- UTILITIES
-- ═══════════════════════════════════════════════════════════════════════════

-- Darktide format_values entries are sometimes tables (e.g. { value = 0.05 },
-- { [1] = "5%" }, { value = "5%", ... }) rather than plain scalars. Localize
-- refuses table context values ("Missing context value"), so we flatten each
-- entry down to a scalar before passing it as Localize context.
local function _fv_scalar(v)
    if type(v) == "number" then return v end
    if type(v) == "string" then return v end
    if type(v) == "function" then
        local ok, r = pcall(v)
        if ok then return _fv_scalar(r) end
        return nil
    end
    if type(v) ~= "table" then return nil end
    for _, k in ipairs({ "value", "modifier", "amount", "multiplier", 1, 2 }) do
        local x = _fv_scalar(v[k])
        if type(x) == "number" then return x end
        if type(x) == "string" then return x end
    end
    for _, x in pairs(v) do
        local x2 = _fv_scalar(x)
        if type(x2) == "number" then return x2 end
        if type(x2) == "string" then return x2 end
    end
    return nil
end

-- Localize context must carry the *display* numbers, not raw multipliers:
-- the game formats format_values through value_manipulation before feeding them
-- to Localize (see MergedTalentStats FORMATING_FUNCTIONS). Apply the same
-- conversion so descriptions resolve {dr} -> "2.5" instead of "0.975".
local function _fv_display(v)
    if type(v) == "table" then
        local manip = v.value_manipulation
        local raw = v.value
        if type(manip) == "function" and type(raw) == "number" then
            local ok, r = pcall(manip, raw)
            if ok then return r end
        end
    end
    return _fv_scalar(v)
end

local _fv_format_plain
local function _flatten_fv_context(context)
    if type(context) ~= "table" then return {} end
    local out = {}
    for k, v in pairs(context) do
        out[k] = _fv_format_plain(v)
    end
    return out
end

local function _raw_lookup(key)
    if type(key) ~= "string" then return nil end
    local lm = Managers and Managers.localization
    if lm and lm._lookup then
        local ok, r = pcall(function() return lm:_lookup(key) end)
        if ok and type(r) == "string" and r ~= "" and not r:match("^<unlocalized") then return r end
    end
    local ok, r = pcall(Localize, key)
    if ok and type(r) == "string" and r ~= "" and not r:match("^<unlocalized") then return r end
    return nil
end

-- Resolve a nested {LOC_...} reference (some talent templates embed other
-- talents' name keys, e.g. {LOC_TALENT_ADAMANT}) to its localized text, with a
-- recursion guard. Returns "" when the key cannot be resolved.
local _nested_resolve
_nested_resolve = function(key, depth)
    depth = depth or 0
    if depth > 3 then return "" end
    local raw = _raw_lookup(key)
    if not raw then raw = _raw_lookup(string.lower(key)) end
    if not raw then raw = _raw_lookup(string.upper(key)) end
    if not raw then return "" end
    local out = raw:gsub("{%s*([%w_]+)%s*:?[^}]*}", function(inner)
        if inner:match("^[Ll][Oo][Cc]_") then
            return _nested_resolve(inner, depth + 1)
        end
        return ""
    end)
    return (out:gsub("{#[^}]*}", ""))
end

-- Remove bare LOC_/loc_... key tokens that leaked past Localize's nested lookup
-- (the game returns the raw key text when a {loc_...} reference cannot be
-- resolved). Matches any case and only whole tokens (frontier anchored) so
-- normal words are never touched. Best-effort: resolve via the game loc table,
-- otherwise drop the token.
local function _strip_loc_tokens(str)
    if type(str) ~= "string" or not str:match("%f[%a][Ll][Oo][Cc]_") then return str end
    return (str:gsub("%f[%a][Ll][Oo][Cc]_[%w_]+", function(key)
        return _nested_resolve(key)
    end))
end

-- Drop the game's <unlocalized "KEY": string not found> sentinel that leaks
-- into localized templates when a nested key is missing from the loc table.
-- Applied on every string that reaches the UI (labels, conditions, tooltips).
local function _strip_unlocalized(str)
    if type(str) ~= "string" then return str end
    return (str:gsub("<[Uu]nlocalized[^>]*>", ""))
end

-- Normalize a talent's format_values for Localize: it may be a table, a
-- function (old-style: format_values = function(default_parameter) ... end),
-- or absent. Returns a table or nil.
local function _fv_context(talent)
    local fv = talent and talent.format_values
    if type(fv) == "function" then
        local ok, r = pcall(fv, talent and talent.default_parameter)
        if ok and type(r) == "table" then return r end
        local ok2, r2 = pcall(fv)
        if ok2 and type(r2) == "table" then return r2 end
        return nil
    end
    if type(fv) == "table" then return fv end
    return nil
end

local TextUtilities = nil
pcall(function()
    TextUtilities = require("scripts/utilities/ui/text")
end)

local function _num_decimals(value)
    local only_decimals = value - math.floor(value)
    local has_digit_10 = false
    local has_digit_100 = false
    local digit_10_v = only_decimals * 10
    if digit_10_v > 1 then has_digit_10 = true end
    only_decimals = digit_10_v - math.floor(digit_10_v)
    local digit_100_v = only_decimals * 10
    if digit_100_v > 1 then has_digit_100 = true end
    if has_digit_100 then return 2
    elseif has_digit_10 then return 1
    else return 0 end
end

-- Resolve a format_values `find_value` config (the game's buff_template family)
-- to a plain number, mirroring TalentLayoutParser's FIND_VALUE_FUNCTIONS
-- buff_template: walk BuffTemplates[<name>][path...] with an optional tier
-- (points_spent defaults to 1 = first talent_override). Only the buff_template
-- family is handled here; damage/base_damage/armor_modifier configs need the
-- game's damage profile calculation and are left to the game parser (which is
-- the display authority). Returns nil when the path cannot be resolved.
local function _find_value_num(find_config)
    if type(find_config) ~= "table" then return nil end
    local base
    local bt_name = find_config.buff_template_name
    if type(bt_name) == "string" and BuffTemplates then
        base = BuffTemplates[bt_name]
    end
    if type(base) ~= "table" then return nil end
    if find_config.tier then
        local overrides = base.talent_overrides
        if type(overrides) ~= "table" or #overrides == 0 then return nil end
        base = overrides[1]
    end
    local path = find_config.path
    if type(path) ~= "table" or #path == 0 then return nil end
    local node = base
    for i = 1, #path - 1 do
        if type(node) ~= "table" then return nil end
        node = node[path[i]]
    end
    if type(node) ~= "table" then return nil end
    return node[path[#path]]
end

-- Format a single format_values entry for DISPLAY: applies value_manipulation,
-- formats per format_type (percentage -> "X%", number -> decimals), prefix/suffix,
-- and colors it with value_color like the game does.
local function _fv_format(v)
    if type(v) ~= "table" then
        local s = _fv_scalar(v)
        return s ~= nil and tostring(s) or ""
    end
    local raw = v.value
    if type(v.find_value) == "table" then
        -- find_value entries carry no literal `value`; load the number from the
        -- buff template so the description shows real numbers instead of "nil".
        local ok, fv = pcall(_find_value_num, v.find_value)
        if ok and type(fv) == "number" then
            raw = fv
        elseif type(v.find_value.value) ~= nil then
            raw = v.find_value.value
        end
    end
    local val = raw
    local manip = v.value_manipulation
    if type(manip) == "function" and type(raw) == "number" then
        local ok, r = pcall(manip, raw)
        if ok then val = r end
    end
    local format_type = v.format_type
    local num_decimals = v.num_decimals
    local str
    if format_type == "loc_string" then
        -- Value is a localization KEY (e.g. "loc_talent_ability_adamant_grenade"),
        -- not literal text. Localize it so raw loc_ keys never leak into the
        -- description; fall back to the key itself if it cannot be resolved.
        local loc = _raw_lookup(val)
        str = loc or tostring(val)
    elseif type(val) == "number" then
        if format_type == "percentage" then
            if type(manip) ~= "function" then val = val * 100 end
            num_decimals = num_decimals or _num_decimals(val)
            local formatter = num_decimals and num_decimals > 0 and string.format("%%.%df", num_decimals) or "%d"
            str = string.format(formatter, val) .. "%"
        elseif format_type == "number" then
            num_decimals = num_decimals or _num_decimals(val)
            local formatter = num_decimals and num_decimals > 0 and string.format("%%.%df", num_decimals) or "%d"
            str = string.format(formatter, val)
        else
            str = tostring(val)
        end
    else
        str = tostring(val)
    end
    if v.prefix then str = v.prefix .. str end
    if v.suffix then str = str .. v.suffix end
    if v.value_color and TextUtilities and TextUtilities.apply_color_to_text then
        str = TextUtilities.apply_color_to_text(tostring(str), v.value_color)
    end
    return str
end

-- Display string without color markup (used by the plain/parsing path so
-- percentage/number regexes never see {#color(...)} tags).
_fv_format_plain = function(v)
    local s = _fv_format(v)
    if type(s) == "string" then
        s = s:gsub("{#[^}]*}", "")
    end
    return s
end

-- Build a FULL context for Localize: every format_values key gets its display
-- string, and every {placeholder} / {key:format} found in the raw template that
-- has no entry gets "" so Localize never logs "Missing context value" and no
-- raw {DAMAGE:%S}-style template leaks into the UI. Placeholder lookup is
-- case-insensitive (templates may use {DAMAGE:...} vs format_values "damage").
local function _full_fv_context(context, raw_template)
    local full = {}
    if type(context) == "table" then
        for k, v in pairs(context) do
            local str = _fv_format(v)
            full[k] = str
            local lk = string.lower(k)
            local uk = string.upper(k)
            if full[lk] == nil then full[lk] = str end
            if full[uk] == nil then full[uk] = str end
        end
    end
    if type(raw_template) == "string" then
        for ph in raw_template:gmatch("{%s*([%w_]+)%s*:?[^}]*}") do
            if full[ph] == nil then
                if ph:match("^[Ll][Oo][Cc]_") then
                    full[ph] = _nested_resolve(ph)
                else
                    full[ph] = full[string.lower(ph)] or full[string.upper(ph)] or ""
                end
            end
        end
    end
    return full
end

-- DISPLAY localization: Localize with a full formatted context. This preserves
-- value formatting (percentages, decimals) and lets Enhanced_descriptions /
-- value_color color the values, unlike a raw _lookup + gsub which yields plain
-- white text with unformatted numbers. Falls back to raw + gsub if Localize
-- returns nothing usable.
local function _localize(s, context)
    if type(s) ~= "string" or s == "" then return nil end
    local r = _raw_lookup(s)
    if not r then return nil end
    local full = _full_fv_context(context, r)
    local ok, out = pcall(Localize, s, true, full)
    if ok and type(out) == "string" and out ~= "" and not out:match("^[Ll][Oo][Cc]_") and not out:match("^<unlocalized") then
        -- Strip any leftover {key} / {key:format} placeholders that neither the
        -- game nor Enhanced_descriptions managed to resolve. This keeps ED color
        -- markup ({#color(...)}) intact because {#...} does not match [%w_].
        out = out:gsub("{%s*[%w_]+%s*:?[^}]*}", "")
        out = _strip_loc_tokens(out)
        out = _strip_unlocalized(out)
        return out ~= "" and out or nil
    end
    local flat = _flatten_fv_context(context)
    local o2 = r:gsub("{%s*([%w_]+)%s*:?[^}]*}", function(key)
        if key:match("^[Ll][Oo][Cc]_") then
            return _nested_resolve(key)
        end
        local v = flat[key]
        if v == nil then v = flat[string.lower(key)] or flat[string.upper(key)] end
        if v == nil then return "" end
        return tostring(v)
    end)
    o2 = _strip_loc_tokens(o2)
    o2 = _strip_unlocalized(o2)
    return o2 ~= "" and o2 or nil
end

-- PARSING localization: clean text (raw template + gsub with numbers, no color
-- tags), so percentage/number regexes in the stat parser are not disturbed by
-- Enhanced_descriptions color markup.
local function _localize_plain(s, context)
    if type(s) ~= "string" or s == "" then return nil end
    local r = _raw_lookup(s)
    if not r then return nil end
    local flat = _flatten_fv_context(context)
    local out = r:gsub("{%s*([%w_]+)%s*:?[^}]*}", function(key)
        if key:match("^[Ll][Oo][Cc]_") then
            return _nested_resolve(key)
        end
        local v = flat[key]
        if v == nil then v = flat[string.lower(key)] or flat[string.upper(key)] end
        if v == nil then return "" end
        return tostring(v)
    end)
    out = _strip_loc_tokens(out)
    out = _strip_unlocalized(out)
    return out ~= "" and out or nil
end

-- Description text as a plain string regardless of the raw description shape.
-- Single-line keys go through _localize_plain; multi-line description TABLES
-- (broker/stimm talents build a table of loc keys) are localized line by line
-- with the shared format context and joined with newlines. Returns "" when
-- nothing could be resolved so callers never have to handle a table.
local function _loc_desc_string(desc_key, context)
    if type(desc_key) == "string" then
        local s = _localize_plain(desc_key, context)
        if s then return s end
        if desc_key:match("^LOC_[A-Z_]+$") then return "" end
        return desc_key
    elseif type(desc_key) == "table" then
        local parts = {}
        for i = 1, #desc_key do
            local el = desc_key[i]
            if type(el) == "string" then
                local s = _localize_plain(el, context)
                s = s and _strip_unlocalized(s) or s
                if s and s ~= "" and not s:match("^<unlocalized") then parts[#parts + 1] = s end
            end
        end
        if #parts > 0 then return table.concat(parts, "\n") end
    end
    return ""
end

local function _fmt_num(v)
    if type(v) ~= "number" then return "0" end
    if v == math.floor(v) then return string.format("%d", v) end
    return string.format("%.2f", v)
end

local function _target_info(target)
    local c = StatModel.classify(target, 1)
    local bucket = (c and c.bucket) or "pct"
    local label = (StatModel.LABELS and StatModel.LABELS[target])
        or (StatModel.label and StatModel.label(target))
        or (c and c.label) or tostring(target)
    -- Belt & suspenders: never let the game's <unlocalized> sentinel reach a
    -- synergy title / tooltip even if a label resolver regenerated it.
    label = _strip_unlocalized(label)
    if label == "" then label = (c and c.label) or tostring(target) end
    return bucket, label
end

local OFFENSIVE = {
    crit_chance = true, crit_damage = true, ranged_crit_chance = true, ranged_crit_damage = true,
    melee_crit_chance = true, melee_crit_damage = true, attack_speed = true, power = true, damage = true,
    weakspot_damage = true, rending = true, flak_damage = true, carapace_damage = true,
    unarmored_damage = true, maniac_damage = true, specialist_damage = true, elite_damage = true,
    cleave = true, companion_damage = true, impact = true, stagger = true,
}
local DEFENSIVE = {
    toughness_damage_reduction = true, damage_reduction = true, max_health = true, max_toughness = true,
    toughness_regen = true, stamina = true, stamina_regen = true, movement_speed = true,
    cooldown_reduction = true,
}

local function _cat_bonus(target)
    if OFFENSIVE[target] then return "dps" end
    if DEFENSIVE[target] then return "survivability" end
    return "complementary"
end

-- "+X%" (pct) or "+N" (flat), WITHOUT the name — for the title
local function _fmt_short(target, value)
    local bucket = _target_info(target)
    if bucket == "flat" then return "+" .. _fmt_num(value) end
    return "+" .. string.format("%.0f", value) .. "%"
end

-- "+X% Label" / "+N Label" — for the tooltip (per-talent)
local function _fmt_stat_value(target, value)
    local bucket, label = _target_info(target)
    if bucket == "flat" then
        return string.format("+%s %s", _fmt_num(value), label)
    end
    return string.format("+%.0f%% %s", value, label)
end

-- Short description of a talent's CONDITION for the tooltip.
-- Returns nil for talents whose description is not conditional (no trigger
-- keywords) so the tooltip stays clean for plain always-on passives.
local CONDITION_HINTS = {
    "when ", "after ", "on kill", "on hit", "on crit", "on weakspot",
    "on stagger", "on block", "on push", "on dodge", "while ", "during ",
    "upon ", "for each ", "below ", "at full", "spend ", "the first ",
    "every ", "gain a ", "stacks", "stacking",
}

local function _short_condition(talent, reg, is_conditional)
    if reg and reg.note and reg.note ~= "" then return reg.note end
    if not is_conditional then return nil end
    local raw = talent and (talent.description or talent.desc)
    local dl = _loc_desc_string(raw, _fv_context(talent))
    -- Localization may fail and return a raw key string; skip raw keys.
    if dl == "" then return nil end
    if dl:match("^LOC_[A-Z_]+$") then return nil end
    if dl == "" then return nil end
    -- Strip percentage clutter from the description so the condition
    -- text shows only the trigger, e.g. "+5% Crit Chance on kill" → "Crit Chance on kill"
    dl = dl:gsub("%+?%d+%.?%d*%%", ""):gsub("^[%s,;.%-]*", ""):gsub("%s+", " ")
    local cut = (dl:find("[%.]") or dl:find("\n") or #dl)
    local s = dl:sub(1, cut)
    s = s:gsub("^%s*", ""):gsub("%s*$", "")
    if #s > 72 then s = s:sub(1, 69) .. "..." end
    -- Drop garbage snippets: stray LOC keys, bare numbers ("0.", "0.2") or pure
    -- sign/number lines left by unresolved placeholders.
    s = _strip_unlocalized(s)
    s = s:gsub("^%s*", ""):gsub("%s*$", "")
    if s == "" or s:match("LOC_") or s:match("^%d") or s:match("^%.") or s:match("^[+%-]?%d+%.?%d*$") then
        return nil
    end
    return s ~= "" and s or nil
end

-- ═══════════════════════════════════════════════════════════════════════════
-- HYBRID DESCRIPTION PARSER (fallback for dynamic talents)
-- ═══════════════════════════════════════════════════════════════════════════
--
-- Some talents (e.g. adamant_forceful) have no static stat_buffs
-- or proc_stat_buffs — their effects are implemented purely in Lua functions.
-- For these, we parse the localized description and extract the numbers.
--
-- Supported patterns:
--   "+X% Damage"         → damage = X%
--   "X% increased Power" → power = X%
--   "per stack, max N"   → multiply by N (max_stacks)

-- Description keywords → internal stat names.
local DESC_STAT_MAP = {
    -- Toughness / DR (damage taken reduction)
    ["toughness damage reduction"] = "toughness_damage_reduction",
    ["toughness dr"] = "toughness_damage_reduction",
    ["tdr"] = "toughness_damage_reduction",
    ["damage reduction"] = "damage_reduction",
    ["damage resistance"] = "damage_reduction",
    ["damage resist"] = "damage_reduction",
    ["damage taken"] = "toughness_damage_reduction",
    ["toughness replenishment"] = "toughness_replenish",
    ["toughness replenish"] = "toughness_replenish",
    ["toughness regained"] = "toughness_replenish",
    ["toughness regeneration"] = "toughness_regen",
    ["toughness regen"] = "toughness_regen",
    ["toughness restored"] = "toughness_regen",
    ["toughness on kill"] = "toughness_replenish",
    ["toughness on hit"] = "toughness_replenish",
    ["toughness"] = "max_toughness",
    -- Damage (general and typed)
    ["ranged damage"] = "ranged_damage",
    ["melee damage"] = "melee_damage",
    ["bleed damage"] = "bleed_damage",
    ["burn damage"] = "burn_damage",
    ["soulblaze damage"] = "burn_damage",
    ["warp damage"] = "warp_damage",
    ["grenade damage"] = "grenade_damage",
    ["weak spot damage"] = "weakspot_damage",
    ["weakspot damage"] = "weakspot_damage",
    ["finesse damage"] = "weakspot_damage",
    ["finesse"] = "weakspot_damage",
    ["headshot damage"] = "weakspot_damage",
    ["critical strike damage"] = "crit_damage",
    ["crit damage"] = "crit_damage",
    ["critical damage"] = "crit_damage",
    -- Armor-type damage
    ["elite damage"] = "elite_damage",
    ["specialist damage"] = "specialist_damage",
    ["special damage"] = "specialist_damage",
    ["unyielding damage"] = "unyielding_damage",
    ["ogryn damage"] = "unyielding_damage",
    ["monstrosity damage"] = "unyielding_damage",
    ["monster damage"] = "unyielding_damage",
    ["carapace damage"] = "carapace_damage",
    ["flak damage"] = "flak_damage",
    ["unarmored damage"] = "unarmored_damage",
    ["maniac damage"] = "maniac_damage",
    ["damage vs elites"] = "elite_damage",
    ["damage vs specialist"] = "specialist_damage",
    ["damage vs monsters"] = "unyielding_damage",
    ["damage"] = "damage",
    -- Power
    ["power level"] = "power",
    ["melee power"] = "power",
    ["ranged power"] = "power",
    ["power"] = "power",
    -- Crit
    ["critical strike chance"] = "crit_chance",
    ["crit chance"] = "crit_chance",
    ["critical chance"] = "crit_chance",
    ["melee crit chance"] = "crit_chance",
    ["ranged crit chance"] = "crit_chance",
    -- Attack speed
    ["attack speed"] = "attack_speed",
    ["melee attack speed"] = "attack_speed",
    ["fire rate"] = "attack_speed",
    ["rate of fire"] = "attack_speed",
    ["reload speed"] = "reload_speed",
    ["reload"] = "reload_speed",
    -- Cleave / Hit mass
    ["cleave"] = "cleave",
    ["hit mass"] = "cleave",
    ["mass"] = "cleave",
    -- Impact / Stagger / Suppression
    ["impact"] = "impact",
    ["stagger"] = "stagger",
    ["knockback"] = "stagger",
    ["suppression"] = "stagger",
    -- Rending / Brittleness
    ["rending"] = "rending",
    ["brittleness"] = "rending",
    -- Movement
    ["movement speed"] = "movement_speed",
    ["move speed"] = "movement_speed",
    ["sprint speed"] = "movement_speed",
    ["dodge distance"] = "dodge_distance",
    ["dodge speed"] = "dodge_speed",
    ["dodge"] = "dodge_distance",
    ["effective dodges"] = "dodge_distance",
    -- Cooldown
    ["cooldown reduction"] = "cooldown_reduction",
    ["cooldown"] = "cooldown_reduction",
    ["ability cooldown"] = "cooldown_reduction",
    ["combat ability cooldown"] = "cooldown_reduction",
    ["ability recharge"] = "cooldown_reduction",
    -- Health / Toughness (flat)
    ["max health"] = "max_health",
    ["health"] = "health",
    ["max toughness"] = "max_toughness",
    -- Stamina
    ["stamina regeneration"] = "stamina_regen",
    ["stamina regen"] = "stamina_regen",
    ["stamina"] = "stamina",
    ["block cost"] = "block_cost",
    -- Corruption
    ["corruption resistance"] = "corruption_resistance",
    ["corruption resist"] = "corruption_resistance",
    ["corruption"] = "corruption_resistance",
    -- Peril (Psyker)
    ["peril generation"] = "peril_generation",
    ["peril"] = "peril_generation",
    ["warp charge"] = "warp_charge",
    ["quell speed"] = "quell_speed",
    ["quell"] = "quell_speed",
    -- Ammo
    ["ammo"] = "ammo",
    ["ammo reserve"] = "ammo",
    ["clip size"] = "ammo",
    ["magazine"] = "ammo",
    -- Companion (Arbiter)
    ["companion damage"] = "companion_damage",
    ["mastiff damage"] = "companion_damage",
    ["dog damage"] = "companion_damage",
    -- Gas / Toxin
    ["gas resistance"] = "toxic_gas_resistance",
    ["toxic"] = "toxic_gas_resistance",
    ["gas"] = "toxic_gas_resistance",
}

-- Per-talent stat remap: applied globally (both structural and description paths).
-- Some talents' game data stores "damage_reduction" but the bonus actually
-- applies to TDR, not general DR.
--
-- NOTE: exact talent IDs (e.g. Canine Morale) were previously unknown and the
-- hard block never fired. We now ALSO remap by buff_template_name / tid PATTERN,
-- so any dog/companion/mastiff/whistle/canine talent is forced to TDR and a
-- general-DR contribution from it is dropped entirely. Hold the Line / Forceful
-- (Arbites) genuinely grant general DR and are explicitly kept as DR.
local GLOBAL_STAT_REMAP = {
    -- Dog / companion / cyber-mastiff talents: TDR only, never general DR.
    adamant_whistle = { damage_reduction = "toughness_damage_reduction" },
    adamant_pinning_dog_kills_buff_allies = { damage_reduction = "toughness_damage_reduction" },
    adamant_companion_coherency = { damage_reduction = "toughness_damage_reduction" },
    adamant_area_buff_drone_improved = { damage_reduction = "toughness_damage_reduction" },
    adamant_drone_buff_talent = { damage_reduction = "toughness_damage_reduction" },
    adamant_drone_debuff_talent = { damage_reduction = "toughness_damage_reduction" },
    adamant_canine_morale = { damage_reduction = "toughness_damage_reduction" },
    -- Hold the Line / Forceful: explicitly GENERAL damage reduction (kept as DR).
    -- Listed here only to document intent; no remap needed.
    adamant_hold_the_line = {},
    adamant_forceful_resolution = {},
}

-- Tid patterns that unambiguously mean "dog / companion / cyber-mastiff" and
-- therefore only ever grant Toughness Damage Reduction, never general DR.
local DOG_TID_PATTERNS = { "whistle", "mastiff", "dog", "companion", "canine", "adamant_pet" }
-- Buff-template-name patterns that likewise mark a TDR-only (dog) source.
local DOG_BUFF_PATTERNS = { "whistle", "mastiff", "dog", "companion", "canine" }

local function _tid_is_dog(tid)
    if not tid then return false end
    local l = string.lower(tid)
    for i = 1, #DOG_TID_PATTERNS do
        if string.find(l, DOG_TID_PATTERNS[i], 1, true) then return true end
    end
    return false
end

local function _buff_name_is_dog(bt_name)
    if not bt_name or type(bt_name) ~= "string" then return false end
    local l = string.lower(bt_name)
    for i = 1, #DOG_BUFF_PATTERNS do
        if string.find(l, DOG_BUFF_PATTERNS[i], 1, true) then return true end
    end
    return false
end

-- format_values carry the *display* numbers the game renders into a talent's
-- tooltip. Function-driven talents (Forceful, Hold the Line / staggers, etc.)
-- expose no stat_buffs on their buff templates, so format_values are the only
-- trustworthy numeric source — and, unlike localized description text, they are
-- language-independent.
--
-- The raw `value` in an entry is a *fraction / multiplier* (e.g. dr=0.975 means
-- 2.5% DR per stack, damage_taken_multiplier=0.97 means 3% per stack). The game
-- supplies a `value_manipulation` function that converts it to the tooltip
-- display number (2.5, 3, ...). We call that function when present and only
-- fall back to heuristic math ((1-v)*100 or v*100) otherwise.
--
-- Keys we can interpret as player stats. Vulnerability-style keys (damage_taken
-- on enemy debuffs, *_reduction on enemy debuffs) and pure formatting keys
-- (duration, cooldown, range, stacks, nuncio_name, ...) are deliberately absent.
local FV_KEY_MAP = {
    dr = "damage_reduction",
    damage_reduction = "damage_reduction",
    damage_taken_multiplier = "damage_reduction",
    tdr = "toughness_damage_reduction",
    toughness_damage_taken_multiplier = "toughness_damage_reduction",
    damage = "damage",
    cleave = "cleave",
    attack_speed = "attack_speed",
    toughness = "max_toughness",
    impact = "impact",
    crit_chance = "crit_chance",
    companion_damage = "companion_damage",
}

-- Returns true when at least one stat was extracted from format_values.
local function _extract_format_values(talent, tid, agg, tid_val, cond_flags, _add_stat_fn)
    local fv = talent and talent.format_values
    if type(fv) ~= "table" then return false end
    local reg = TalentRegistry and TalentRegistry.get(tid)

    -- A format_values entry carries its number either as a literal value
    -- (reduced by _fv_scalar) or as a find_value pointing at a buff template
    -- (e.g. attack_speed -> the proc buff's stat_buffs.melee_attack_speed).
    -- Resolve both; the buff template is authoritative when present.
    local function _entry_value(entry)
        if type(entry) == "table" and type(entry.find_value) == "table" then
            local ok, r = pcall(_find_value_num, entry.find_value)
            if ok and type(r) == "number" then return r end
        end
        local v = _fv_scalar(entry)
        if type(v) == "string" then
            v = tonumber(v:match("[-+]?%d*%.?%d+"))
        end
        return v
    end

    -- The number of stacks a stat applies at is NOT the talent's global gauge:
    -- each stat is granted by a specific buff template and scales with THAT
    -- template's max_stacks. Adrenaline Junkie is the canonical case — its gauge
    -- caps at 30 (adrenaline stacks) but the frenzy proc that grants attack
    -- speed caps at 1, so the +10% attack speed must not become +300%.
    local function _entry_stacks(entry)
        if type(entry) == "table" and type(entry.find_value) == "table" then
            local bt_name = entry.find_value.buff_template_name
            if type(bt_name) == "string" and BuffTemplates then
                local bt = BuffTemplates[bt_name]
                if type(bt) == "table" and type(bt.max_stacks) == "number" and bt.max_stacks >= 1 then
                    local n = math.floor(bt.max_stacks)
                    local ov = TalentRegistry and TalentRegistry.stack_override(bt_name)
                    if type(ov) == "number" and ov >= 1 then n = math.floor(ov) end
                    return n
                end
            end
        end
        return nil
    end

    -- Fallback for entries with no buff reference: the talent's own
    -- stacks/max_stacks format value (which may itself be a find_value config
    -- pointing at the stack-gauge buff).
    local function _global_stacks()
        local sv = fv.stacks or fv.max_stacks
        local n
        if type(sv) == "table" and type(sv.find_value) == "table" then
            local ok, r = pcall(_find_value_num, sv.find_value)
            if ok and type(r) == "number" then n = r end
        end
        if type(n) ~= "number" then
            local s = _fv_scalar(sv)
            if type(s) == "string" then
                s = tonumber(s:match("[-+]?%d*%.?%d+"))
            end
            n = s
        end
        if type(n) == "number" and n > 1 and n < 100 then
            return math.floor(n)
        end
        return nil
    end

    local global_stacks = _global_stacks()

    local found = false
    for key, stat_name in pairs(FV_KEY_MAP) do
        local entry = fv[key]
        if entry ~= nil then
            local v = _entry_value(entry)
            if type(v) == "number" and v ~= 0 then
                -- The game's own formatter is authoritative when present.
                local pct = nil
                if type(entry) == "table" and type(entry.value_manipulation) == "function" then
                    local ok, r = pcall(entry.value_manipulation, v)
                    if ok and type(r) == "number" then
                        pct = math.abs(r)
                    end
                end
                if not pct then
                    if string.find(key, "multiplier", 1, true) then
                        pct = (math.abs(v) <= 1) and ((1 - v) * 100) or v
                    else
                        pct = (math.abs(v) <= 1) and (v * 100) or v
                    end
                end
                if pct > 0 and pct < 500 then
                    -- Apply the same per-tid remap the description path uses
                    -- (e.g. drone/companion talents report display "damage_reduction"
                    -- but actually grant Toughness DR).
                    local remap = GLOBAL_STAT_REMAP[tid]
                    local final_st = (remap and remap[stat_name]) or stat_name
                    -- Some format_values describe FLAT bonuses: value_manipulation
                    -- already yields the full tooltip amount and the stat must NOT
                    -- be stack-scaled, even when the talent also carries a stack
                    -- gauge. Registered per-talent via format_flat_stats, e.g.
                    -- Terminus Warrant: its +Toughness DR is a flat melee-switch
                    -- bonus, not a per-stack effect.
                    local flat_override = reg and reg.format_flat_stats and reg.format_flat_stats[final_st]
                    local stacks = 1
                    if not flat_override then
                        stacks = _entry_stacks(entry) or global_stacks or 1
                    end
                    _add_stat_fn(agg, tid_val, final_st, pct / 100.0 * stacks, tid, cond_flags)
                    if cond_flags then cond_flags[tid] = true end
                    found = true
                end
            end
        end
    end
    return found
end

local function _parse_description_stats(talent, tid, agg, tid_val, cond_flags, _add_stat_fn)
    if not talent then return end
    -- Language-independent extraction from format_values takes priority.
    if _extract_format_values(talent, tid, agg, tid_val, cond_flags, _add_stat_fn) then
        return
    end
    local raw = talent.description or talent.desc
    if not raw then return end
    -- Pass format_values as context so localized descriptions resolve their
    -- {placeholder} values (e.g. {damage_taken_multiplier}, {tdr}). Without
    -- this, Localize errors with "Missing context value" and returns nil,
    -- which silently kills the description fallback for function-driven
    -- talents (Forceful, Hold the Line, etc.).
    local desc = _localize_plain(raw, _fv_context(talent))
    if not desc or desc == "" or desc:match("^LOC_[A-Z_]+$") then return end

    -- Mark as conditional (description-based bonuses are conditional by nature)
    if cond_flags then cond_flags[tid] = true end

    local lower = string.lower(desc)

    -- Extract "max N stacks" or "N stacks" multiplier
    local max_stacks = 1
    local stacks_match = lower:match("max[%s]+(%d+)[%s]*stacks?")
    if not stacks_match then
        stacks_match = lower:match("(%d+)[%s]*stacks?")
    end
    if stacks_match then
        max_stacks = tonumber(stacks_match) or 1
        max_stacks = math.max(1, max_stacks)
    end

    -- Find all percentage values and match keywords in surrounding text.
    local pos = 1
    while true do
        local pct_start, pct_end, pct_str = string.find(desc, "([%+]?%d+%.?%d*)%%", pos)
        if not pct_start then break end
        pos = pct_end + 1
        local val = tonumber(pct_str)
        if val and val > 0 and val < 500 then
            local fraction = val / 100.0
            -- Find the CLOSEST keyword to this percentage position.
            -- Text after the % is checked in a short window to avoid false
            -- matches from unrelated text later in the description.
            local best = nil
            local after_text = string.lower(string.sub(desc, pct_end + 1, pct_end + 80))
            local before_text = string.lower(string.sub(desc, math.max(1, pct_start - 80), pct_start - 1))
            for keyword, stat_name in pairs(DESC_STAT_MAP) do
                local pos = after_text:find(keyword, 1, true)
                if pos then
                    if not best or pos < best.pos then
                        best = { kw = keyword, st = stat_name, pos = pos, len = #keyword }
                    end
                end
                pos = before_text:find(keyword, 1, true)
                if pos then
                    local rpos = #before_text - pos - #keyword + 1
                    if not best or rpos < best.pos then
                        best = { kw = keyword, st = stat_name, pos = rpos, len = #keyword }
                    end
                end
            end
            if best then
                local remap = GLOBAL_STAT_REMAP[tid]
                local final_st = remap and remap[best.st] and remap[best.st] or best.st
                -- Dog/companion talents: never general DR from description parsing.
                if final_st == "damage_reduction" and _tid_is_dog(tid) then
                    final_st = "toughness_damage_reduction"
                end
                _add_stat_fn(agg, tid_val, final_st, fraction * max_stacks, tid, cond_flags)
                cond_flags[tid] = true
            end
        end
    end
end

-- ═══════════════════════════════════════════════════════════════════════════
-- RESOLVING ALL TALENT STATS (max hypothetical)
-- ═══════════════════════════════════════════════════════════════════════════
--
-- Collect ALL sources of a talent's bonus and reduce each to its MAX value:
--   * stat_buffs / passive (numbers) / stat_bonuses / buffs / conditional_stat_buffs
--     -> base value (the talent itself does not stack)
--   * buff templates (stat_buffs, conditional_stat_buffs) -> value * max_stacks
--   * lerped -> cap (max)
--   * proc_buff -> stats in the child buff (child_buff_template), * max_stacks
--
-- Per-(target,tid) cap: a single node can emit several raw keys into one
-- target — take MAX, do not sum. Different nodes still add up.
--   agg[target] = { value, tids={}, contribs={[tid]=value} }

local function _add_stat(agg, tid_val, stat_name, val, tid, cond_flags)
    local c = StatModel.classify(stat_name, val)
    if not c then return end
    -- Internal coherency-aura metadata field, not a real stat. It leaked into
    -- the aggregates as a bogus "Priority" synergy (adamant_companion_coherency
    -- emits it). Exclude it so it never appears as a synergy row.
    if stat_name == "priority" then return end
    -- Global per-talent stat remap (e.g. DR → TDR for Canine Morale)
    --
    -- HARD BLOCK / REMAP for dog/companion/cyber-mastiff talents: they grant
    -- Toughness Damage Reduction ONLY, never general Damage Reduction.
    -- Detected three ways (any one is enough):
    --   1. the talent's own buff_template_name matched a dog pattern
    --   2. the talent id matches a dog pattern (covers Canine Morale etc.)
    --   3. a child buff referenced during resolution was a dog buff
    local is_dog = false
    if cond_flags then
        if cond_flags._is_dog_buff then is_dog = true end
        if cond_flags._dog_buff_names then
            for bn in pairs(cond_flags._dog_buff_names) do
                if _buff_name_is_dog(bn) then is_dog = true; break end
            end
        end
    end
    if not is_dog and _tid_is_dog(tid) then is_dog = true end

    if c.target == "damage_reduction" and is_dog then
        -- Dog talent never contributes to general DR. Remap to TDR instead so
        -- it still appears (correctly) in the Toughness DR synergy.
        c = { target = "toughness_damage_reduction", bucket = c.bucket, value = c.value }
    end

    local remap = GLOBAL_STAT_REMAP[tid]
    if remap and remap[c.target] then
        c = { target = remap[c.target], bucket = c.bucket, value = c.value }
    end
    -- Flat (absolute) bonuses are always-on PASSIVES, not synergies.
    if c.bucket == "flat" then return end
    local target = c.target
    local key = target .. "\0" .. tid
    local cur = tid_val[key] or 0
    if c.value > cur then
        if not agg[target] then agg[target] = { value = 0, tids = {}, contribs = {} } end
        agg[target].value = agg[target].value + (c.value - cur)
        tid_val[key] = c.value
        agg[target].contribs[tid] = c.value
        local found = false
        for _, t in ipairs(agg[target].tids) do
            if t == tid then found = true; break end
        end
        if not found then agg[target].tids[#agg[target].tids + 1] = tid end
    end
end

local function _resolve_talent_stats(talent, tid, agg, tid_val, cond_flags)
    if not talent then return end

    -- Reset per-talent dog-buff flags (cond_flags is shared across talents, so
    -- we MUST clear them at the start of each talent's resolution).
    if cond_flags then
        cond_flags._is_dog_buff = nil
        cond_flags._dog_buff_names = {}
    end

    -- If the talent drives a dog/mastiff/whistle buff, it gives TDR only,
    -- never general damage reduction. Block all damage_reduction stats from it.
    local is_dog_buff = false
    local bt_name = talent.passive and talent.passive.buff_template_name
    if not bt_name and talent.coherency and talent.coherency.buff_template_name then
        bt_name = talent.coherency.buff_template_name
    end
    if type(bt_name) == "string" then
        if _buff_name_is_dog(bt_name) then
            is_dog_buff = true
            if cond_flags then cond_flags._dog_buff_names[bt_name] = true end
        end
    end
    if is_dog_buff and cond_flags then cond_flags._is_dog_buff = true end

    local function _direct(tbl, mult, is_conditional)
        if not tbl or type(tbl) ~= "table" then return end
        for k, v in pairs(tbl) do
            local nv
            if type(v) == "number" then
                nv = v
            elseif type(v) == "table" then
                nv = v.value or v.modifier or v.amount or v.multiplier
            end
            if type(nv) == "number" and nv ~= 0 then
                _add_stat(agg, tid_val, k, nv * (mult or 1), tid, cond_flags)
                if is_conditional and cond_flags then cond_flags[tid] = true end
            end
        end
    end

    local buff_refs = {}
    local function _add_ref(name)
        if type(name) == "string" and name ~= "" then
            if _buff_name_is_dog(name) and cond_flags then
                cond_flags._dog_buff_names[name] = true
                cond_flags._is_dog_buff = true
            end
            buff_refs[#buff_refs + 1] = name
        end
    end

    -- Recursively scan the talent table for stat tables and buff-template
    -- references. This catches nested layouts (passive.coherency.ability,
    -- talent_overrides, sub-talents, etc.) without hard-coding every path.
    local CONTAINER_KEYS = {
        passive = true, coherency = true, ability = true, combat_ability = true,
        active = true, talent_overrides = true, buffs = true,
        proc_buff = true, child_buff_template = true, child_buff_templates = true,
    }
    local STAT_KEYS = {
        stat_buffs = true, conditional_stat_buffs = true, stat_bonuses = true,
    }

    local scanned = {}
    local function _scan(obj, is_conditional)
        if type(obj) ~= "table" then return end
        if scanned[obj] then return end
        scanned[obj] = true

        for k, v in pairs(obj) do
            -- Buff-template references anywhere in the structure.
            if (k == "buff_template_name" or k == "child_buff_template") and type(v) == "string" then
                _add_ref(v)
            elseif k == "child_buff_templates" and type(v) == "table" then
                for _, cn in ipairs(v) do _add_ref(cn) end
            -- Direct numeric stat tables.
            elseif STAT_KEYS[k] and type(v) == "table" then
                local cond = is_conditional or (k == "conditional_stat_buffs") or (k == "coherency")
                _direct(v, 1, cond)
            -- Buffs array: may contain stat tables or template names.
            elseif k == "buffs" and type(v) == "table" then
                for _, b in ipairs(v) do
                    if type(b) == "string" then
                        _add_ref(b)
                    elseif type(b) == "table" then
                        if b.buff_template_name then _add_ref(b.buff_template_name) end
                        local bs = b.stat or b.type or b.stat_name
                        local bv = b.value or b.modifier or b.amount
                        if bs and type(bv) == "number" then _add_stat(agg, tid_val, bs, bv, tid, cond_flags) end
                        _scan(b, is_conditional)
                    end
                end
            -- Known container tables: recurse. Strings here are buff-template names.
            elseif CONTAINER_KEYS[k] then
                if type(v) == "string" then
                    _add_ref(v)
                elseif type(v) == "table" then
                    local next_cond = is_conditional
                        or (k == "coherency")
                        or (k == "conditional_stat_buffs")
                        or (k == "proc_buff")
                    if k == "talent_overrides" then
                        for _, ov in ipairs(v) do _scan(ov, is_conditional) end
                    else
                        _scan(v, next_cond)
                    end
                    -- After recursing into the container, extract any direct
                    -- numeric or table-valued stats at THIS level. This catches
                    -- patterns like passive = { toughness_damage_reduction = 0.08 }
                    -- that the recursive scan alone would miss.
                    for sk, sv in pairs(v) do
                        if type(sv) == "number" and sv ~= 0 then
                            _add_stat(agg, tid_val, sk, sv, tid, cond_flags)
                            if next_cond and cond_flags then cond_flags[tid] = true end
                        elseif type(sv) == "table" then
                            local nv = sv.value or sv.modifier or sv.amount or sv.multiplier
                            if type(nv) == "number" and nv ~= 0 then
                                _add_stat(agg, tid_val, sk, nv, tid, cond_flags)
                                if next_cond and cond_flags then cond_flags[tid] = true end
                            end
                        end
                    end
                end
            end
        end
    end

    _scan(talent, false)

    -- DIAG: log buff references found and resolution status.
    if DebugFileLog and #buff_refs > 0 then
        DebugFileLog.write("[SYN-RESOLVE] tid=" .. tostring(tid) .. " buff_refs=" .. tostring(#buff_refs) .. " names=[" .. table.concat(buff_refs, ",") .. "]")
    end
    local _diag_resolved, _diag_missed = 0, 0

    -- Resolve collected buff templates into stats (max hypothetical).
    local _diag_bt_done = false
    local function _extract(tmpl, buff_name)
        if not tmpl or type(tmpl) ~= "table" then return end
        -- DIAG: dump the first few buff templates to see their actual structure
        if not _diag_bt_done and DebugFileLog and _diag_resolved <= 4 then
            _diag_bt_done = (_diag_resolved == 4)
            local tkeys = {}
            for k, v in pairs(tmpl) do
                local vt = type(v)
                if vt == "table" then
                    local inner = {}
                    local count = 0
                    for k2 in pairs(v) do
                        count = count + 1
                        if count <= 4 then inner[#inner + 1] = tostring(k2) end
                    end
                    vt = "t{" .. table.concat(inner, ",") .. (count > 4 and "..." or "") .. "}"
                elseif vt == "number" then
                    vt = tostring(v)
                end
                tkeys[#tkeys + 1] = tostring(k) .. "=" .. vt
            end
            DebugFileLog.write("[SYN-BT] template=" .. tostring(buff_name) .. " keys=[" .. table.concat(tkeys, " | ") .. "]")
            if tmpl.stat_buffs then
                for sk, sv in pairs(tmpl.stat_buffs) do
                    local vt = type(sv)
                    DebugFileLog.write("[SYN-BT]   stat_buffs." .. tostring(sk) .. "=" .. tostring(sv) .. " type=" .. vt)
                end
            end
            if tmpl.buffs and type(tmpl.buffs) == "table" then
                DebugFileLog.write("[SYN-BT]   has buffs array (len=" .. tostring(#tmpl.buffs) .. ")")
            end
            DebugFileLog.write("[SYN-BT]   has_stat_buffs=" .. tostring(tmpl.stat_buffs ~= nil) .. " has_cond_sb=" .. tostring(tmpl.conditional_stat_buffs ~= nil) .. " has_lerp=" .. tostring(tmpl.lerped_stat_buffs ~= nil) .. " max_stacks=" .. tostring(tmpl.max_stacks or 1))
        end
        local max_stacks = tmpl.max_stacks
        local ov = TalentRegistry and TalentRegistry.stack_override(buff_name)
        if type(ov) == "number" then max_stacks = ov end
        if type(max_stacks) ~= "number" or max_stacks < 1 then max_stacks = 1 end

        -- Buffs with stacks, conditional sections, lerped values or proc children
        -- are not plain always-on passives.
        if cond_flags then
            if max_stacks > 1 then cond_flags[tid] = true end
            if tmpl.conditional_stat_buffs then cond_flags[tid] = true end
            if tmpl.lerped_stat_buffs then cond_flags[tid] = true end
            if tmpl.proc_buff then cond_flags[tid] = true end
        end

        -- stat_buffs (with talent_overrides fallback)
        local src = tmpl.stat_buffs
        if (not src or not next(src)) and tmpl.talent_overrides and tmpl.talent_overrides[1] then
            src = tmpl.talent_overrides[1].stat_buffs
        end
        if src and type(src) == "table" then
            for k, v in pairs(src) do
                local nv
                if type(v) == "number" then nv = v
                elseif type(v) == "table" then nv = v.value or v.modifier or v.amount or v.multiplier end
                if type(nv) == "number" and nv ~= 0 then _add_stat(agg, tid_val, k, nv * max_stacks, tid, cond_flags) end
            end
        end

        -- proc_stat_buffs — many proc-based talents use this field instead of stat_buffs
        -- e.g. adamant_dodge_grants_damage has proc_stat_buffs={damage=...}, no stat_buffs
        local psrc = tmpl.proc_stat_buffs
        if psrc and type(psrc) == "table" then
            for k, v in pairs(psrc) do
                local nv
                if type(v) == "number" then nv = v
                elseif type(v) == "table" then nv = v.value or v.modifier or v.amount or v.multiplier end
                if type(nv) == "number" and nv ~= 0 then _add_stat(agg, tid_val, k, nv * max_stacks, tid, cond_flags) end
            end
        end

        -- conditional_stat_buffs: table or function predicate
        -- Also handles conditional_stat_buffs_func (function variant)
        local cond = tmpl.conditional_stat_buffs or tmpl.conditional_stat_buffs_func
        if type(cond) == "function" then
            local ok, res = pcall(cond, tmpl.template_data or {}, tmpl.template_context or {})
            if ok and type(res) == "table" then cond = res else cond = nil end
        elseif type(cond) ~= "table" then
            cond = nil
        end
        if cond then
            for k, v in pairs(cond) do
                local nv
                if type(v) == "number" then nv = v
                elseif type(v) == "table" then nv = v.value or v.modifier or v.amount or v.multiplier end
                if type(nv) == "number" and nv ~= 0 then _add_stat(agg, tid_val, k, nv * max_stacks, tid, cond_flags) end
            end
        end

        -- lerped_stat_buffs: cap is max value
        if tmpl.lerped_stat_buffs and type(tmpl.lerped_stat_buffs) == "table" then
            for k, spec in pairs(tmpl.lerped_stat_buffs) do
                local maxv
                if type(spec) == "table" then
                    maxv = spec.max or spec.to or spec[2]
                elseif type(spec) == "number" then
                    maxv = spec
                end
                if type(maxv) == "number" then _add_stat(agg, tid_val, k, maxv, tid, cond_flags) end
            end
        end

        -- proc_buff: stats live in the child buff -> enqueue it
        if tmpl.proc_buff and type(tmpl.proc_buff) == "table" then
            local pb = tmpl.proc_buff.buff_template_name or tmpl.proc_buff.child_buff_template
            if type(pb) == "string" then buff_refs[#buff_refs + 1] = pb end
        end
    end

    local seen = {}
    local queue = {}
    for _, bn in ipairs(buff_refs) do queue[#queue + 1] = bn end
    while #queue > 0 do
        local bn = table.remove(queue, 1)
        if not seen[bn] then
            seen[bn] = true
            local tmpl = BuffTemplates[bn]
            if tmpl then
                _diag_resolved = _diag_resolved + 1
                _extract(tmpl, bn)
                local child = tmpl.child_buff_template
                if child then queue[#queue + 1] = child end
                local children = tmpl.child_buff_templates
                if type(children) == "table" then
                    for _, cn in ipairs(children) do queue[#queue + 1] = cn end
                end
            else
                _diag_missed = _diag_missed + 1
                if DebugFileLog then DebugFileLog.write("[SYN-RESOLVE] tid=" .. tostring(tid) .. " MISS " .. tostring(bn)) end
            end
        end
    end
    if DebugFileLog and #buff_refs > 0 then
        DebugFileLog.write("[SYN-RESOLVE] tid=" .. tostring(tid) .. " resolved=" .. tostring(_diag_resolved) .. " missed=" .. tostring(_diag_missed) .. " BT_nil=" .. tostring(BuffTemplates == nil))
    end

    -- DIAG: surface every talent that contributes to DR / TDR so we can confirm
    -- Canine Morale (→ TDR), Hold the Line & Forceful (→ DR) land in the right
    -- bucket. One-time per talent (guard by _diag_dr_done set).
    if DebugFileLog then
        SynergyDetector._diag_dr_seen = SynergyDetector._diag_dr_seen or {}
        if not SynergyDetector._diag_dr_seen[tid] then
            SynergyDetector._diag_dr_seen[tid] = true
            local dr, tdr = 0, 0
            for stat_name, a in pairs(agg) do
                if a.contribs[tid] then
                    if stat_name == "damage_reduction" then dr = a.contribs[tid] end
                    if stat_name == "toughness_damage_reduction" then tdr = a.contribs[tid] end
                end
            end
            if dr ~= 0 or tdr ~= 0 then
                local bts = {}
                for bn in pairs(cond_flags and cond_flags._dog_buff_names or {}) do bts[#bts + 1] = bn end
                DebugFileLog.write("[SYN-DR] tid=" .. tostring(tid) .. " DR=" .. tostring(dr) .. " TDR=" .. tostring(tdr) .. " dog=" .. tostring(_tid_is_dog(tid)) .. " dog_buffs=[" .. table.concat(bts, ",") .. "]")
            end
        end
    end
end

-- ═══════════════════════════════════════════════════════════════════════════
-- BUILDING ENTRIES
-- ═══════════════════════════════════════════════════════════════════════════

-- per-talent: { name, icon, fmt, condition }
local function _build_sources(targets, agg, tid_to_name, talents_meta)
    local by_tid = {}
    for _, t in ipairs(targets) do
        local a = agg[t]
        if a and a.contribs then
            for tid, v in pairs(a.contribs) do
                local cur = by_tid[tid]
                if not cur or v > cur.value then
                    by_tid[tid] = { value = v, stat = t }
                end
            end
        end
    end
    local sources = {}
    for tid, info in pairs(by_tid) do
        local meta = talents_meta[tid]
        local talent = meta and meta._talent
        local icon = talent and (talent.icon or talent.large_icon or talent.small_icon or talent.hud_icon) or ""
        sources[#sources + 1] = {
            tid = tid,
            name = ((tid_to_name[tid] or tid):gsub("_", " "):gsub("%s+", " ")):match("^%s*(.-)%s*$"),
            icon = type(icon) == "string" and icon or "",
            fmt = _fmt_stat_value(info.stat, info.value),
            condition = meta and meta.condition,
            conditional = meta and meta.conditional,
            desc = meta and meta.description or nil,
        }
    end
    table.sort(sources, function(a, b)
        local va = tonumber((a.fmt:match("([%d%.]+)"))) or 0
        local vb = tonumber((b.fmt:match("([%d%.]+)"))) or 0
        return va > vb
    end)
    return sources
end

local function _build_entries(agg, talents_meta, tid_to_name)
    local entries = {}

    -- SYNERGIES: one row per characteristic with >=2 talents
    local stat_list = {}
    for t, a in pairs(agg) do
        if a.value > 0 and #a.tids >= 2 then stat_list[#stat_list + 1] = t end
    end
    table.sort(stat_list, function(a, b)
        local ca = OFFENSIVE[a] and 0 or (DEFENSIVE[a] and 1 or 2)
        local cb = OFFENSIVE[b] and 0 or (DEFENSIVE[b] and 1 or 2)
        if ca ~= cb then return ca < cb end
        return (agg[a].value or 0) > (agg[b].value or 0)
    end)
    -- One-time diagnostic dump so we can see why synergies are/aren't produced.
    if not SynergyDetector._diag_filter_done then
        SynergyDetector._diag_filter_done = true
        if #stat_list == 0 then
            DebugFileLog.write("[SYNDIAG] no candidate targets with >=2 talents (agg empty or all single-source)")
        else
            local parts = { "[SYNDIAG] candidates with >=2 talents:" }
            for _, t in ipairs(stat_list) do
                local a = agg[t]
                local _, label = _target_info(t)
                local srcs = {}
                for _, tid in ipairs(a.tids) do
                    local meta = talents_meta[tid]
                    srcs[#srcs + 1] = tostring(tid)
                        .. "(t=" .. tostring(meta and meta.type) .. ",c=" .. tostring(meta and meta.conditional) .. ")"
                end
                parts[#parts + 1] = label .. " value=" .. _fmt_short(t, a.value) .. " srcs=[" .. table.concat(srcs, ",") .. "]"
            end
            DebugFileLog.write(table.concat(parts, " | "))
        end
        if mod and DebugFileLog then
            local names = {}
            for _, t in ipairs(stat_list) do
                local _, label = _target_info(t)
                names[#names + 1] = tostring(label)
            end
            DebugFileLog.write("[STTM-SYNDIAG] candidates: " .. (#stat_list > 0 and table.concat(names, " | ") or "NONE"))
        end
    end

    for _, t in ipairs(stat_list) do
        local a = agg[t]
        local n = #a.tids
        local bucket, label = _target_info(t)

        -- Exclude any synergy where ALL sources are unconditional passives or
        -- hidden mechanics. Always-on passive bonuses are NOT synergies by
        -- definition (rule 3 of Synergy_table.md). Keystones, auras, abilities,
        -- blitzes and any conditional source are always valid.
        local all_passive = true
        for _, tid in ipairs(a.tids) do
            local meta = talents_meta[tid]
            if not meta then
                all_passive = false
                break
            end
            if meta.conditional then
                all_passive = false
                break
            end
            local ttype = meta.type
            if ttype and ttype ~= "passive" and ttype ~= "hidden" then
                all_passive = false
                break
            end
        end
        if not all_passive then
            entries[#entries + 1] = {
                title = string.format("%d talents stack %s: %s", n, label, _fmt_short(t, a.value)),
                primary_stat = t,
                stat_label = label,
                count = n,
                value_str = _fmt_short(t, a.value),
                bonus_type = _cat_bonus(t),
                description = nil,
                detail = "",
                source_names = _build_sources({ t }, agg, tid_to_name, talents_meta),
            }
        end
    end

    return entries
end

-- ═══════════════════════════════════════════════════════════════════════════
-- MAIN ENTRY POINT
-- ═══════════════════════════════════════════════════════════════════════════

function SynergyDetector._compute(talent_ids, archetype, tid_to_name)
    talent_ids = talent_ids or {}
    archetype = archetype or {}
    tid_to_name = tid_to_name or {}
    -- When called from the UI the archetype arrives as a plain string
    -- ("adamant"). Resolve the real talents table from game Archetypes the
    -- same way StatCalculator does, so _resolve_talent_stats can read
    -- talent.passive / buff_template_name directly.
    local talents_tbl = (type(archetype) == "table" and archetype.talents) or nil
    if not talents_tbl and type(archetype) == "string" then
        local ok_A, Archetypes = pcall(require, "scripts/settings/archetype/archetypes")
        if ok_A and Archetypes then
            local arch_def = Archetypes[archetype]
            talents_tbl = arch_def and arch_def.talents
        end
    end
    local agg = {}
    local tid_val = {}
    local talents_meta = {}
    local talent_cond_flags = {}
    local idx = 0

    -- Fallback to the same parser the rest of STTM uses, so sub-talents and
    -- node variants that are not present in Archetypes[arch].talents are still
    -- resolved.
    local _tp_tree_cache = {}
    local function _tp_get_raw(tid2, arch_key)
        if not arch_key or not TalentParser or not TalentParser.get_talent_tree then return nil end
        if not _tp_tree_cache[arch_key] then
            local ok, tree = pcall(TalentParser.get_talent_tree, TalentParser, arch_key)
            _tp_tree_cache[arch_key] = (ok and tree) or nil
        end
        local tree = _tp_tree_cache[arch_key]
        local node = tree and tree.nodes and tree.nodes[tid2]
        return node and node.raw_data
    end

    for _, tid in ipairs(talent_ids) do
        local talent = (type(archetype) == "table" and (archetype.talents and archetype.talents[tid]) or archetype[tid])
            or (talents_tbl and talents_tbl[tid])
        local data_src = talent and "archetypes" or nil
        if not talent and type(archetype) == "string" then
            talent = _tp_get_raw(tid, archetype)
            data_src = talent and "talent_parser" or nil
        end
        if not tid_to_name[tid] then
            local loc_name = talent and _localize(talent.display_name or talent.name)
            if not loc_name or loc_name:match("^LOC_[A-Z_]+$") then
                loc_name = nil
            end
            tid_to_name[tid] = loc_name or tostring(tid)
        end

        local reg = TalentRegistry and TalentRegistry.get(tid)
        -- Game talent data is authoritative for type; registry is only for overrides/notes.
        local rtype = (talent and talent.talent_type)
        if not rtype and talent then
            if talent.is_keystone or talent.keystone then rtype = "keystone"
            elseif talent.is_aura or talent.aura then rtype = "aura"
            elseif talent.is_blitz or talent.blitz then rtype = "blitz"
            elseif talent.is_ability or talent.ability or talent.combat_ability then rtype = "ability"
            end
        end
        if not rtype then rtype = (reg and reg.type) end
        local rcond = (reg and reg.conditional) or false

        -- In the raw Archetype table descriptions are localization keys, not plain text.
        local desc_key = talent and (talent.description or talent.desc)
        local loc_desc = _loc_desc_string(desc_key, _fv_context(talent))

        if talent then
            _resolve_talent_stats(talent, tid, agg, tid_val, talent_cond_flags)
            -- format_values / description parsing runs for EVERY talent, not only
            -- when structural extraction found nothing. Structural + format_values
            -- cover different stat surfaces (buff templates vs tooltip display), and
            -- _add_stat dedupes per (target, tid) via max, so no double counting.
            _parse_description_stats(talent, tid, agg, tid_val, talent_cond_flags, _add_stat)
        end

        -- Final conditional flag: registry override, data-driven conditional
        -- sources, or localized description keywords (fallback for unknown data).
        if not rcond then
            if talent_cond_flags[tid] then
                rcond = true
            else
                local dl = string.lower(loc_desc)
                for _, hint in ipairs(CONDITION_HINTS) do
                    if string.find(dl, hint, 1, true) then
                        rcond = true
                        break
                    end
                end
            end
        end
        rcond = not not rcond

        talents_meta[tid] = {
            id = tid,
            name = tid_to_name[tid],
            type = rtype,
            conditional = rcond,
            hidden_note = TalentRegistry and TalentRegistry.hidden_note(tid),
            description = loc_desc,
            condition = _short_condition(talent, reg, rcond),
            _talent = talent,
            _reg = reg,
        }

        -- PER-TALENT DIAGNOSTIC: dump structure and collected stats.
        -- Runs once per archetype session so we can see what the game
        -- data actually contains and why synergies are/aren't produced.
        if not SynergyDetector._diag_done_full and DebugFileLog then
            DebugFileLog.write("[SYN-DIAG] --- talent #" .. tostring(idx) .. " tid=" .. tostring(tid) .. " src=" .. tostring(data_src or "MISSING") .. " ---")
            if talent then
                local top_keys = {}
                for k, v in pairs(talent) do
                    local vt = type(v)
                    if vt == "table" then
                        local inner = {}
                        for k2 in pairs(v) do inner[#inner + 1] = tostring(k2) end
                        vt = "t{" .. table.concat(inner, ",") .. "}"
                    elseif vt == "number" then
                        vt = tostring(v)
                    end
                    top_keys[#top_keys + 1] = tostring(k) .. "=" .. vt
                end
                DebugFileLog.write("[SYN-DIAG]   keys: " .. table.concat(top_keys, " | "))
                local fv = talent.format_values
                if type(fv) == "table" then
                    local function _dump(v2, depth)
                        if depth > 3 then return "..." end
                        if type(v2) == "number" then return tostring(v2) end
                        if type(v2) == "string" then return '"' .. v2 .. '"' end
                        if type(v2) ~= "table" then return tostring(type(v2)) end
                        local parts = {}
                        for k3, v3 in pairs(v2) do
                            parts[#parts + 1] = tostring(k3) .. "=" .. _dump(v3, depth + 1)
                        end
                        table.sort(parts)
                        return "t{" .. table.concat(parts, ", ") .. "}"
                    end
                    local fv_out = {}
                    for k2, v2 in pairs(fv) do
                        fv_out[#fv_out + 1] = tostring(k2) .. "=" .. _dump(v2, 1)
                    end
                    table.sort(fv_out)
                    DebugFileLog.write("[SYN-DIAG]   format_values: " .. table.concat(fv_out, " | "))
                else
                    DebugFileLog.write("[SYN-DIAG]   format_values: nil")
                end
                local bt_name = talent.passive and type(talent.passive) == "table" and talent.passive.buff_template_name or nil
                DebugFileLog.write("[SYN-DIAG]   passive.bt_name=" .. tostring(bt_name or "nil"))
                if talent.stat_buffs and type(talent.stat_buffs) == "table" then
                    local sb = {}
                    for k, v in pairs(talent.stat_buffs) do
                        local vs = tostring(v)
                        if type(v) == "table" then vs = "t{val="..tostring(v.value or v.modifier).."}" end
                        sb[#sb + 1] = tostring(k) .. "=" .. vs
                    end
                    DebugFileLog.write("[SYN-DIAG]   stat_buffs: " .. table.concat(sb, ", "))
                else
                    DebugFileLog.write("[SYN-DIAG]   stat_buffs: nil/empty")
                end
                local coh_bt = talent.coherency and type(talent.coherency) == "table" and talent.coherency.buff_template_name or nil
                if coh_bt then DebugFileLog.write("[SYN-DIAG]   coherency.bt_name=" .. tostring(coh_bt)) end
            else
                DebugFileLog.write("[SYN-DIAG]   talent table is NIL (not found in Archetypes or TalentParser)")
            end
        end
        idx = idx + 1
    end

    if not SynergyDetector._diag_done_full and DebugFileLog then
        SynergyDetector._diag_done_full = true
        DebugFileLog.write("[SYN-DIAG] BuffTemplates_loaded=" .. tostring(BuffTemplates ~= nil and type(BuffTemplates) == "table"))
        if BuffTemplates and type(BuffTemplates) == "table" then
            local bt_count = 0
            for _ in pairs(BuffTemplates) do bt_count = bt_count + 1 end
            DebugFileLog.write("[SYN-DIAG] BuffTemplates entry count=" .. tostring(bt_count))
            -- Show a sample of Adamant/Arbiter buff names for comparison
            local samples = {}
            for k, v in pairs(BuffTemplates) do
                if type(k) == "string" and (k:find("adamant") or k:find("arbite")) then
                    samples[#samples + 1] = k .. "(sb=" .. tostring(v.stat_buffs ~= nil) .. ")"
                    if #samples >= 30 then break end
                end
            end
            if #samples > 0 then
                DebugFileLog.write("[SYN-DIAG] BuffTemplates adamant/arbite samples(" .. tostring(#samples) .. "): " .. table.concat(samples, " | "))
            else
                DebugFileLog.write("[SYN-DIAG] BuffTemplates adamant/arbite samples: NONE found")
            end
        end
        -- Summary: which talents produced which stats
        local tids_by_stat = {}
        for stat_name, a in pairs(agg) do
            if #a.tids >= 1 then
                local list = {}
                for _, t in ipairs(a.tids) do list[#list + 1] = tostring(t) end
                DebugFileLog.write("[SYN-DIAG] stat=" .. stat_name .. " tids=[" .. table.concat(list, ",") .. "] val=" .. tostring(a.value))
            end
        end
    end

    return _build_entries(agg, talents_meta, tid_to_name)
end

function SynergyDetector.analyze(talent_ids, archetype, tid_to_name)
    local ok, res = pcall(function()
        return SynergyDetector._compute(talent_ids, archetype, tid_to_name)
    end)
    if ok and res then return res end
    if mod and mod.warning then
        mod:warning("[STTM] SynergyDetector error: " .. tostring(res):gsub("%%", "%%%%"))
    end
    return {}
end

-- Localize a talent's description for display/search: ED-aware, values resolved
-- through the talent's format_values, leftover LOC keys stripped. Used by the
-- search filter / pinned talent block so descriptions match the talent tree.
function SynergyDetector.localize_desc(talent, points_spent)
    if type(talent) ~= "table" then return nil end
    local fv = _fv_context(talent)
    points_spent = points_spent or 1

    -- Primary: the game's TalentLayoutParser.talent_description. Authoritative
    -- for display — it resolves find_value (buff_template, damage profiles),
    -- per-point tiers, per-index format_values and multi-line description
    -- tables exactly like the talent tree tooltip. Markup stripped afterwards.
    if _load_talent_layout_parser() then
        local ok, gdesc = pcall(TalentLayoutParser.talent_description, talent, points_spent, {255,255,255,255})
        if ok and type(gdesc) == "string" and gdesc ~= "" and not gdesc:match("^<unlocalized") then
            gdesc = gdesc:gsub("{#[^}]*}", "")
            gdesc = _strip_loc_tokens(gdesc)
            if gdesc ~= "" then return gdesc end
        end
    end

    -- STTM fallback: ED-aware localization of a single loc key.
    local key = talent.description or talent.desc
    if type(key) == "string" and key ~= "" then
        local out = _localize(key, fv)
        if not out then
            local r = _raw_lookup(key)
            if type(r) == "string" then
                out = (r:gsub("{#[^}]*}", ""):gsub("{%s*[%w_]+%s*:?[^}]*}", ""))
                out = _strip_loc_tokens(out)
            end
        end
        if out and out ~= "" then return out end
    elseif type(key) == "table" then
        -- Multi-line description table (broker/stimm talents): localize each
        -- line with the shared format context and join with newlines.
        local parts = {}
        for i = 1, #key do
            local el = key[i]
            if type(el) == "string" then
                local s = _localize_plain(el, fv)
                if s and s ~= "" and not s:match("^<unlocalized") then parts[#parts + 1] = s end
            end
        end
        if #parts > 0 then return table.concat(parts, "\n") end
    end
    return nil
end

-- ═══════════════════════════════════════════════════════════════════════════
-- STUBS (backwards compatibility)
-- ═══════════════════════════════════════════════════════════════════════════

function SynergyDetector.initialize() end
function SynergyDetector.detect(talent_ids, archetype) return SynergyDetector.analyze(talent_ids, archetype, {}) end
function SynergyDetector.get_potential(talent_id, archetype, talent_ids) return {} end
function SynergyDetector.get_active() return {} end

return SynergyDetector
