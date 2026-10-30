local mod = get_mod('better_buff_management')

-- Readable tooltip info (name / subtitle / description) for a buff template name, resolved lazily
-- on hover and cached per buff. Sources, in order: the talent whose own buff this is, the weapon
-- blessing (trait item) that spawns it, the talent a sub-buff (stack / proc buff) belongs to (game
-- text + a generated duration / stacks line), vanilla display keys, the handwritten table
-- (buff_descriptions.lua), lines generated from the template data, else a prettified internal
-- name. Every lookup into game data is pcall'd:
-- one odd talent or item must never break the editor.

local BUFF_TEMPLATES = require('scripts/settings/buff/buff_templates')

local BuffInfo = {}

local CACHE = {} -- buff name -> info
local TALENTS = nil -- buff name -> { talent, archetype } from passive / coherency buffs
local TALENTS_BY_VALUE = nil -- buff name -> { talent, archetype } from format_values find_value lookups
local TALENTS_BY_KEY = nil -- talent name -> { talent, archetype } (buff templates' related_talents)
local TRAIT_ITEMS = nil -- trait name -> trait master item

local function catalog()
    return mod.catalog
end

-- Talents keep their buffs in passive.buff_template_name / coherency.buff_template_name (string or
-- array). format_values.*.find_value.buff_template_name only names the buff a displayed number is
-- read from, so it is a weaker link, used when nothing else matches.
local function _build_talents()
    local primary, by_value, by_key = {}, {}, {}
    local ArchetypeTalents = require('scripts/settings/ability/archetype_talents/archetype_talents')
    -- Base talents are copied into every archetype's table; they belong to no class.
    local base = ArchetypeTalents.none or {}

    local function add(map, names, talent, archetype)
        if type(names) == 'string' then
            names = { names }
        end
        if type(names) ~= 'table' then
            return
        end
        for i = 1, #names do
            local name = names[i]
            if type(name) == 'string' and name ~= '' and map[name] == nil then
                map[name] = { talent = talent, archetype = archetype }
            end
        end
    end

    for archetype, talents in pairs(ArchetypeTalents) do
        if type(talents) == 'table' then
            for talent_name, talent in pairs(talents) do
                if type(talent) == 'table' then
                    local owner = (archetype ~= 'none' and base[talent_name] ~= talent) and archetype or nil
                    add(by_key, talent_name, talent, owner)
                    add(primary, talent.passive and talent.passive.buff_template_name, talent, owner)
                    add(primary, talent.coherency and talent.coherency.buff_template_name, talent, owner)
                    if type(talent.format_values) == 'table' then
                        for _, config in pairs(talent.format_values) do
                            local find_value = type(config) == 'table' and config.find_value
                            if type(find_value) == 'table' then
                                add(by_value, find_value.buff_template_name, talent, owner)
                            end
                        end
                    end
                end
            end
        end
    end

    TALENTS, TALENTS_BY_VALUE, TALENTS_BY_KEY = primary, by_value, by_key
end

-- Only marked built once the master-item cache had content (it is empty outside the game).
local function _trait_items()
    if TRAIT_ITEMS then
        return TRAIT_ITEMS
    end
    local MasterItems = require('scripts/backend/master_items')
    local items = MasterItems.get_cached()
    local map, any = {}, false
    for _, item in pairs(items or {}) do
        any = true
        if type(item) == 'table' and item.item_type == 'TRAIT' then
            local trait = item.trait or item.trait_name
            if type(trait) == 'string' and map[trait] == nil then
                map[trait] = item
            end
        end
    end
    if any then
        TRAIT_ITEMS = map
    end
    return map
end

local function _class_label(archetype)
    local ok, Archetypes = pcall(require, 'scripts/settings/archetype/archetypes')
    local data = ok and Archetypes and Archetypes[archetype]
    if data and data.archetype_name then
        local localized_ok, label = pcall(Localize, data.archetype_name)
        if localized_ok and type(label) == 'string' and label ~= '' then
            return label
        end
    end
    local key = 'class_label_' .. archetype
    local label = mod:localize(key)
    if type(label) ~= 'string' or label == '' or label:find('^<') then
        label = archetype:sub(1, 1):upper() .. archetype:sub(2)
    end
    return label
end

-- Same value colour as vanilla talent tooltips (class selection / stimm builder).
local function _value_color()
    return Color and Color.ui_terminal and Color.ui_terminal(255, true) or nil
end

local function _from_talent(entry)
    local TalentLayoutParser = require('scripts/ui/views/talent_builder_view/utilities/talent_layout_parser')
    local color = _value_color()
    local title = TalentLayoutParser.talent_title(entry.talent, 1, color)
    if type(title) ~= 'string' or title == '' then
        return nil
    end
    local description = TalentLayoutParser.talent_description(entry.talent, 1, color)
    local subtitle = entry.archetype and mod:localize('bbm_tt_class_talent', _class_label(entry.archetype))
        or mod:localize('bbm_tt_talent')
    return { title = title, subtitle = subtitle, description = description }
end

-- Blessing text at its highest tier (rarity 4), as the weapon inspect / mastery views show it.
local function _from_trait(item)
    local Items = require('scripts/utilities/items')
    local title = Items.display_name(item)
    if type(title) ~= 'string' or title == '' or title == '-' then
        return nil
    end
    local description = Items.trait_description(item, 4, 1)
    return { title = title, subtitle = mod:localize('bbm_tt_blessing'), description = description }
end

local function _try(fn, arg)
    local ok, info = pcall(fn, arg)
    if ok then
        return info
    end
    mod:info('tooltip resolve failed: %s', tostring(info))
    return nil
end

-- Names that can stand for this buff: itself, its parent (child / internal proc buffs), the
-- _parent/_child/_proc-stripped name, and the child it spawns.
local function _candidates(name)
    local list, seen = {}, {}
    local function add(value)
        if type(value) == 'string' and value ~= '' and not seen[value] then
            seen[value] = true
            list[#list + 1] = value
        end
    end
    local cat = catalog()
    local parent_by_child = cat and cat.PARENT_BY_CHILD or {}
    local normalized = cat and cat.normalize_buff_name(name) or name
    add(name)
    add(parent_by_child[name])
    add(normalized)
    add(parent_by_child[normalized])
    local template = BUFF_TEMPLATES[name]
    if type(template) == 'table' then
        add(template.child_buff_template)
        if type(template.buff_data) == 'table' then
            add(template.buff_data.internal_buff_name)
        end
    end
    return list
end

local function _prettify(name)
    local words = {}
    for word in name:gmatch('[^_]+') do
        words[#words + 1] = word:sub(1, 1):upper() .. word:sub(2)
    end
    return table.concat(words, ' ')
end

-- ---------------------------------------------------------------------------------------------
-- Handwritten table (models/buff_descriptions.lua) + description auto-generated from the template
-- ---------------------------------------------------------------------------------------------

local HANDWRITTEN = nil -- buff name -> { title, subtitle, description }
local REFERRERS = nil -- buff name -> { template names whose data names this buff }
local CONDITION_NAMES = nil -- ConditionalFunctions function -> function name
local STAT_TYPES = nil -- stat buff name -> 'additive_multiplier' / 'multiplicative_multiplier' / 'value' / 'max_value'

local MAX_LINES = 6

local function _handwritten()
    if HANDWRITTEN == nil then
        local ok, list = pcall(mod.io_dofile, mod,
            'better_buff_management/scripts/mods/better_buff_management/models/buff_descriptions')
        HANDWRITTEN = ok and type(list) == 'table' and list or {}
        if not ok then
            mod:info('buff descriptions failed: %s', tostring(list))
        end
    end
    return HANDWRITTEN
end

-- Which templates name this buff anywhere in their data (child_buff_template, internal_buff_name,
-- buff_to_add, ...). Built once, on the first hover that needs it.
-- ponytail: a depth-3 scan of every template's string values; misses names only built in code.
local function _build_referrers()
    local map = {}
    local function scan(value, owner, depth)
        for _, v in pairs(value) do
            if type(v) == 'string' then
                if v ~= owner and type(BUFF_TEMPLATES[v]) == 'table' then
                    local list = map[v]
                    if not list then
                        list = {}
                        map[v] = list
                    end
                    if list[#list] ~= owner then
                        list[#list + 1] = owner
                    end
                end
            elseif type(v) == 'table' and depth < 3 then
                scan(v, owner, depth + 1)
            end
        end
    end
    for template_name, template in pairs(BUFF_TEMPLATES) do
        if type(template_name) == 'string' and type(template) == 'table' and template.name == template_name then
            scan(template, template_name, 1)
        end
    end
    REFERRERS = map
end

-- The talent a SUB-buff belongs to (not the talent's own passive / coherency buff).
local function _related_talent(name, candidates)
    -- Vanilla's own link (the tactical overlay reads related_talents[1] the same way).
    local template = BUFF_TEMPLATES[name]
    local related = type(template) == 'table' and type(template.related_talents) == 'table'
        and template.related_talents[1]
    if type(related) == 'string' and TALENTS_BY_KEY[related] then
        return TALENTS_BY_KEY[related]
    end
    for i = 2, #candidates do
        local entry = TALENTS[candidates[i]]
        if entry then
            return entry
        end
    end
    if not REFERRERS then
        local ok, err = pcall(_build_referrers)
        if not ok then
            mod:info('buff relation index failed: %s', tostring(err))
            REFERRERS = {}
        end
    end
    -- Two hops: talent passive -> proc buff -> the stack / effect buff that shows the icon.
    local seen = { [name] = true }
    local frontier = { name }
    for _ = 1, 2 do
        local next_frontier = {}
        for i = 1, #frontier do
            local owners = REFERRERS[frontier[i]]
            for k = 1, owners and #owners or 0 do
                local owner = owners[k]
                if TALENTS[owner] then
                    return TALENTS[owner]
                end
                if not seen[owner] then
                    seen[owner] = true
                    next_frontier[#next_frontier + 1] = owner
                end
            end
        end
        frontier = next_frontier
    end
    -- Name prefix: 'veteran_snipers_focus_stat_buff' -> 'veteran_snipers_focus'.
    -- ponytail: naming convention only; wrong when an unrelated talent buff is a name prefix.
    local prefix = name:match('^(.+)_[^_]+$')
    while prefix and prefix:find('_') do
        local entry = TALENTS[prefix] or TALENTS_BY_KEY[prefix]
        if entry then
            return entry
        end
        prefix = prefix:match('^(.+)_[^_]+$')
    end
    for i = 1, #candidates do
        local entry = TALENTS_BY_VALUE[candidates[i]]
        if entry then
            return entry
        end
    end
    return nil
end



local function _colored(text)
    local color = _value_color()
    if type(color) ~= 'table' then
        return text
    end
    return string.format('{#color(%d,%d,%d)}%s{#reset()}', color[2], color[3], color[4], text)
end

-- Up to two decimals, trailing zeros dropped: 0.75 -> '0.75', 7.50 -> '7.5', 10.00 -> '10'.
local function _number(value)
    local text = string.format('%.2f', value):gsub('0+$', ''):gsub('%.$', '')
    return text
end

local function _signed_percent(fraction)
    local percent = fraction * 100
    return _colored((percent >= 0 and '+' or '') .. _number(percent) .. '%')
end

-- 'toughness_regen_rate_multiplier' -> 'Toughness Regen Rate'
local function _stat_label(stat)
    local label = stat:gsub('_multiplier$', ''):gsub('_modifier$', '')
    return _prettify(label)
end

local function _stat_types()
    if not STAT_TYPES then
        local BuffSettings = require('scripts/settings/buff/buff_settings')
        STAT_TYPES = BuffSettings.stat_buff_types or {}
    end
    return STAT_TYPES
end

-- Stat value as the buff system applies it (buff.lua _calculate_stat_buffs): multiplicative stats
-- multiply 1 by the value, additive ones add the value to 1, 'value' stats add it to 0.
local function _stat_value(stat, value)
    local kind = _stat_types()[stat]
    if kind == 'multiplicative_multiplier' then
        return _signed_percent(value - 1)
    elseif kind == 'additive_multiplier' then
        return _signed_percent(value)
    end
    -- ponytail: 'value' stats below 1 are fractions (crit chance 0.05); whole numbers are counts.
    if value ~= 0 and math.abs(value) < 1 then
        return _signed_percent(value)
    end
    return _colored((value >= 0 and '+' or '') .. _number(value))
end

local function _stat_lines(stat_buffs, suffix, out)
    if type(stat_buffs) ~= 'table' then
        return
    end
    local stats = {}
    for stat, value in pairs(stat_buffs) do
        -- Skip values that change nothing (additive 0, multiplicative 1).
        local noop = value == (_stat_types()[stat] == 'multiplicative_multiplier' and 1 or 0)
        if type(stat) == 'string' and type(value) == 'number' and not noop then
            stats[#stats + 1] = stat
        end
    end
    table.sort(stats)
    for i = 1, #stats do
        local stat = stats[i]
        out[#out + 1] = _stat_value(stat, stat_buffs[stat]) .. ' ' .. _stat_label(stat) .. (suffix or '')
    end
end

local CONDITION_TEXT = {
    is_item_slot_wielded = ' while wielded',
    is_item_slot_not_wielded = ' while not wielded',
    has_full_toughness = ' at full Toughness',
    has_stamina = ' while you have Stamina',
    is_reloading = ' while reloading',
    has_empty_clip = ' with an empty magazine',
    is_alternative_fire = ' while aiming',
    melee_weapon_special_active = ' while weapon special is active',
    has_high_warp_charge = ' at high Peril',
    has_high_overheat = ' at high Heat',
    is_lunging = ' while lunging',
    is_sprinting = ' while sprinting',
    is_blocking = ' while blocking',
    at_max_stacks = ' at max stacks',
}

local function _condition_suffix(func)
    if type(func) ~= 'function' then
        return ''
    end
    if not CONDITION_NAMES then
        CONDITION_NAMES = {}
        local ok, ConditionalFunctions = pcall(require, 'scripts/settings/buff/helper_functions/conditional_functions')
        if ok and type(ConditionalFunctions) == 'table' then
            for fn_name, fn in pairs(ConditionalFunctions) do
                CONDITION_NAMES[fn] = fn_name
            end
        end
    end
    return CONDITION_TEXT[CONDITION_NAMES[func]] or ' (conditional)'
end

-- 'on_kill' -> 'On kill'
local function _event_label(event)
    local text = event:gsub('_', ' ')
    return text:sub(1, 1):upper() .. text:sub(2)
end

local function _keyword_line(keywords, prefix)
    if type(keywords) ~= 'table' or #keywords == 0 then
        return nil
    end
    local names = {}
    for i = 1, #keywords do
        if type(keywords[i]) == 'string' then
            names[#names + 1] = _prettify(keywords[i])
        end
    end
    return #names > 0 and (prefix or '') .. table.concat(names, ', ') or nil
end

local function _seconds(value)
    return _colored(_number(value) .. 's')
end

-- Short factual lines from the template data; never more than MAX_LINES - 1 (room for the timing line).
local function _auto_lines(template)
    local lines = {}
    if type(template) ~= 'table' then
        return lines
    end

    _stat_lines(template.stat_buffs, nil, lines)
    _stat_lines(template.conditional_stat_buffs, _condition_suffix(template.conditional_stat_buffs_func), lines)

    if type(template.lerped_stat_buffs) == 'table' then
        for stat, range in pairs(template.lerped_stat_buffs) do
            if type(stat) == 'string' and type(range) == 'table' and type(range.min) == 'number'
                and type(range.max) == 'number' then
                lines[#lines + 1] = _stat_value(stat, range.min) .. ' to ' .. _stat_value(stat, range.max) .. ' '
                    .. _stat_label(stat)
            end
        end
    end

    local steps = template.stepped_stat_buffs
    if type(steps) == 'table' and type(steps[#steps]) == 'table' then
        _stat_lines(steps[#steps], ' (at max stacks)', lines)
    end

    local events = template.proc_events
    if type(events) == 'table' and type(template.proc_stat_buffs) == 'table' then
        local names = {}
        for event, chance in pairs(events) do
            if type(event) == 'string' then
                local label = _event_label(event)
                if type(chance) == 'number' and chance < 1 then
                    label = label .. ' (' .. _colored(_number(chance * 100) .. '%') .. ' chance)'
                end
                names[#names + 1] = label
            end
        end
        table.sort(names)
        local proc_lines = {}
        _stat_lines(template.proc_stat_buffs, nil, proc_lines)
        if #names > 0 and #proc_lines > 0 then
            lines[#lines + 1] = table.concat(names, ' / ') .. ': ' .. table.concat(proc_lines, ', ')
        end
    end

    local stat_count = #lines
    lines[#lines + 1] = _keyword_line(template.keywords)
    lines[#lines + 1] = _keyword_line(template.proc_keywords, 'On proc: ')

    local timing = {}
    if type(template.duration) == 'number' then
        timing[#timing + 1] = 'Duration ' .. _seconds(template.duration)
    end
    if type(template.active_duration) == 'number' then
        timing[#timing + 1] = 'Active ' .. _seconds(template.active_duration)
    end
    if type(template.interval) == 'number' then
        timing[#timing + 1] = 'Every ' .. _seconds(template.interval)
    end
    if type(template.max_stacks) == 'number' and template.max_stacks > 1 then
        -- Stat values apply once per stack (Buff.stat_buff_stacking_count).
        timing[#timing + 1] = 'Max stacks ' .. _colored(_number(template.max_stacks))
            .. (stat_count > 0 and ' (values per stack)' or '')
    end
    if type(template.cooldown_duration) == 'number' then
        timing[#timing + 1] = 'Cooldown ' .. _seconds(template.cooldown_duration)
    end

    -- Keep the timing line; drop surplus stat lines instead.
    local cap = MAX_LINES - 1 - (#timing > 0 and 1 or 0)
    while #lines > cap do
        lines[#lines] = nil
    end
    local effects = #lines
    if #timing > 0 then
        lines[#lines + 1] = table.concat(timing, ', ')
    end
    return lines, effects
end


local function _from_display_keys(template)
    local title = Localize(template.display_title)
    if type(title) ~= 'string' or title == '' then
        return nil
    end
    local description = template.display_description and Localize(template.display_description) or nil
    return { title = title, subtitle = mod:localize('bbm_tt_buff'), description = description }
end

local function _resolve(name)
    if not TALENTS then
        local ok, err = pcall(_build_talents)
        if not ok then
            mod:info('talent index failed: %s', tostring(err))
            TALENTS, TALENTS_BY_VALUE, TALENTS_BY_KEY = {}, {}, {}
        end
    end

    local candidates = _candidates(name)
    local template = BUFF_TEMPLATES[name]

    -- 1. The talent's own passive / coherency buff: the talent text describes it exactly.
    local own = TALENTS[name]
    local info = own and _try(_from_talent, own)
    if info then
        return info
    end

    -- 2. Weapon blessing that spawns this buff (or its parent / child).
    local cat = catalog()
    local buff_to_traits = cat and cat.BUFF_TO_TRAIT_NAMES or {}
    local ok_items, trait_items = pcall(_trait_items)
    trait_items = ok_items and trait_items or {}
    for i = 1, #candidates do
        local candidate = candidates[i]
        local item = trait_items[candidate]
        local traits = buff_to_traits[candidate]
        for k = 1, traits and #traits or 0 do
            item = item or trait_items[traits[k]]
        end
        info = item and _try(_from_trait, item)
        if info then
            return info
        end
    end

    -- 3. Talent sub-buffs (stack / proc / effect buffs of a talent): the game's own talent name and
    -- description win; a generated duration / stacks line is appended when the template has one.
    -- Then vanilla display keys, the handwritten table (enemy / hazard debuffs), generated lines.
    local related = _related_talent(name, candidates)

    local ok, lines, effects = pcall(_auto_lines, template)
    if not ok then
        mod:info('tooltip resolve failed: %s', tostring(lines))
        lines, effects = nil, 0
    end

    if related then
        info = _try(_from_talent, related)
        if info then
            if lines and #lines > effects then
                local text = type(info.description) == 'string' and info.description or ''
                -- The stat lines aren't shown here, so drop their "values per stack" note.
                local timing = lines[#lines]:gsub(' %(values per stack%)', '')
                info.description = (text ~= '' and text .. '\n' or '') .. timing
            end
            return info
        end
    end

    if type(template) == 'table' and type(template.display_title) == 'string' then
        info = _try(_from_display_keys, template)
        if info then
            return info
        end
    end

    local hand = _handwritten()[name]
    if type(hand) == 'table' and type(hand.title) == 'string' then
        return {
            title = hand.title,
            subtitle = hand.subtitle or mod:localize('bbm_tt_buff'),
            description = hand.description,
        }
    end

    if lines and #lines > 0 then
        return {
            title = _prettify(name),
            subtitle = (type(template) == 'table' and template.is_negative and 'Debuff')
                or mod:localize('bbm_tt_buff'),
            description = table.concat(lines, '\n'),
        }
    end

    -- Nothing readable in the template (effect lives in code): the talent's own text is the best we have.
    return nil
end

-- { title, subtitle, description, internal } for a buff template name; never nil.
BuffInfo.get = function(name)
    local info = CACHE[name]
    if info then
        return info
    end
    local ok, resolved = pcall(_resolve, name)
    info = ok and resolved or nil
    if not info then
        info = { title = _prettify(name), subtitle = mod:localize('bbm_tt_buff') }
    end
    if type(info.description) ~= 'string' then
        info.description = ''
    end
    info.internal = name
    CACHE[name] = info
    return info
end

local SEARCH_TEXT = {}

-- Lowercased internal name + title + subtitle + description (colour markup stripped), for the
-- editor's search. Resolves the buff's info on first use.
BuffInfo.search_text = function(name)
    local text = SEARCH_TEXT[name]
    if text then
        return text
    end
    local info = BuffInfo.get(name)
    text = table.concat({ name, name:gsub('_', ' '), info.title or '', info.subtitle or '',
        info.description or '' }, ' ')
    text = text:gsub('{#[^}]*}', ''):gsub('%s+', ' '):lower()
    SEARCH_TEXT[name] = text
    return text
end

return BuffInfo
