local mod = get_mod("LoadoutAnalyzer")

-- ---------------------------------------------------------------------------
-- The end card. Every report is built from a run: { start, summary }, the start and summary
-- lines of a la_rec_*.jsonl file. A run that just ended and one loaded from History are the same
-- data, so drills and recordings show the same card, then and later. Text that depends on the
-- player's language at the time (wave, difficulty, Havoc) is saved in those lines.
-- ---------------------------------------------------------------------------

-- How many lines fit in the report's columns at their font size.
local SUMMARY_LINES, DETAIL_LINES = 13, 18
local last_report, last_report_pages

function mod.report_last_text()
    return last_report
end

-- The same report split up for the window: header, tiles and a page per tab.
function mod.report_last_pages()
    return last_report_pages
end

local function pct(part, whole)
    return whole > 0 and string.format("%.0f%%", 100 * part / whole) or "-"
end

local function percent_change(value, previous)
    return previous > 0 and string.format("%+.0f%%", 100 * (value - previous) / previous) or "-"
end

local END_REASONS = {
    all_dead = "end_all_dead", time_limit = "end_time_limit", stopped = "end_stopped", downed = "end_downed", died = "end_died",
    stop = "end_stop", left_mission = "end_left_mission", left_psykhanium = "end_left_psykhanium", exit = "end_exit", error = "end_error",
}

local function end_reason_text(reason)
    return END_REASONS[reason] and mod:localize(END_REASONS[reason]) or tostring(reason)
end

local OTHER_SOURCE_NAMES = {
    bleed = "other_source_bleed", soulblaze = "other_source_soulblaze", burn = "other_source_burn",
    toxin = "other_source_toxin", shock = "other_source_shock", grenade = "other_source_grenade",
    brain_rupture = "other_source_brain_rupture", sonic_claw = "other_source_sonic_claw",
}
local SWINGS = { "light", "heavy", "special", "other" }
local SWING_NAMES = { light = "swing_light", heavy = "swing_heavy", special = "swing_special", other = "swing_other" }

-- The game's names, as its weapon stats and damage indicator show them. Void shield and unknown aren't in its list.
local ARMOR_NAMES = {
    armored = { loc = "loc_weapon_stats_display_armored", name = "Flak" },
    berserker = { loc = "loc_weapon_stats_display_berzerker", name = "Maniac" },
    disgustingly_resilient = { loc = "loc_weapon_stats_display_disgustingly_resilient", name = "Infested" },
    resistant = { loc = "loc_glossary_armour_type_resistant", name = "Unyielding" },
    super_armor = { loc = "loc_weapon_stats_display_super_armor", name = "Carapace" },
    unarmored = { loc = "loc_weapon_stats_display_unarmored", name = "Unarmored" },
}

local function armor_name(armor)
    local known = ARMOR_NAMES[armor]
    if known then return mod.game_text(known.loc, known.name) end
    if armor == "void_shield" then return mod:localize("armor_void_shield") end
    if armor == "unknown" then return mod:localize("armor_unknown") end
    return tostring(armor)
end

-- "Carapace 12, Flak 30", most hit first. Runs saved before armor was recorded have none.
local function armor_row(by_armor)
    local ids = {}
    for armor in pairs(by_armor or {}) do ids[#ids + 1] = armor end
    if #ids == 0 then return nil end
    table.sort(ids, function(a, b)
        if by_armor[a] ~= by_armor[b] then return by_armor[a] > by_armor[b] end
        return a < b
    end)
    local parts = {}
    for i, armor in ipairs(ids) do parts[i] = string.format("%s %d", armor_name(armor), by_armor[armor]) end
    return "    " .. table.concat(parts, ", ")
end

-- A profile with no group of its own, like Smite, has no translated name.
local function other_source_name(source, data)
    -- The game's own name for the talent, in the player's language.
    if source == "brain_rupture" then
        return mod.game_text("loc_talent_psyker_brain_burst_improved", mod:localize("other_source_brain_rupture"))
    end
    -- Burn that a weapon's own stacks caused (a staff's flames, a blessing): the weapon's name is saved with it.
    if tostring(source):find("^burn_") then
        return string.format("%s - %s", data and data.weapon or tostring(source):gsub("^burn_", ""), mod:localize("other_source_burn"))
    end
    local key = OTHER_SOURCE_NAMES[source]
    return key and mod:localize(key) or (tostring(source):gsub("_", " "))
end

local function hostility_text(hostile)
    return mod:localize(hostile and "enemies_hostile" or "enemies_passive")
end

-- Totals a run doesn't have read as zero: an unfinished recording has few, and a client has no
-- incoming damage. Check the summary itself where zero would be a false statement.
local function totals(summary)
    return setmetatable({}, { __index = function(_, name)
        local value = summary[name]
        if value == nil then return 0 end
        return value
    end })
end

-- This session's last result per setup, so a build swap at the loadout chest shows up as a
-- difference on the next report. Runs cut short by leaving or an error aren't a fair baseline.
local previous_runs = {}
local COMPARED_REASONS = { all_dead = true, time_limit = true, stopped = true, downed = true, died = true }

-- Called as a run ends, so the comparison is saved with it and History shows it too.
function mod.report_compare(start, summary)
    if not start.drill or not COMPARED_REASONS[summary.reason] then return end
    local key = table.concat({
        start.wave or start.drill, tostring(start.boost), tostring(start.difficulty), tostring(start.time_limit), tostring(start.hostile),
        summary.state or "", summary.havoc or "", start.coherency or "",
    }, "|")
    summary.vs = previous_runs[key]
    previous_runs[key] = {
        dps = summary.duration > 0 and summary.damage / summary.duration or 0,
        damage = summary.damage, duration = summary.duration, ammo_spent = summary.ammo_spent, toughness_lost = summary.toughness_lost,
    }
end

-- A column can't scroll, so say what didn't fit instead of drawing past the panel.
local function column(lines, max_lines)
    if #lines <= max_lines then return table.concat(lines, "\n") end
    local shown = {}
    for i = 1, max_lines - 1 do shown[i] = lines[i] end
    shown[max_lines] = mod:localize("more_lines", #lines - max_lines + 1)
    return table.concat(shown, "\n")
end

local function page(left, right, max_lines)
    return { left = column(left, max_lines), right = column(right, max_lines) }
end

-- Biggest first. The name settles ties, so a run always reads the same.
local function sorted_by_damage(by_key)
    local entries = {}
    for key, data in pairs(by_key or {}) do entries[#entries + 1] = { key = key, data = data } end
    table.sort(entries, function(a, b)
        if a.data.damage ~= b.data.damage then return a.data.damage > b.data.damage end
        return a.key < b.key
    end)
    return entries
end

-- One weapon's blessings: how often each was on, and what its hits did with and without it.
-- Runs saved before blessings were recorded have none.
-- The rows for what a blessing added, from the game's own damage calculation and crit roll run again
-- without it. Returns whether there was anything to show.
local function effect_lines(lines, b)
    local shown = false
    if (b.power_hits or 0) > 0 then
        -- Only a blessing that grants power has a Strength row; any stat can add damage
        if b.power_max > 0 then
            lines[#lines + 1] = mod:localize("blessing_strength", 100 * b.power_strength / b.power_hits, 100 * b.power_max)
        end
        lines[#lines + 1] = mod:localize("blessing_extra_damage", b.extra_damage, b.power_hits, b.extra_damage / b.power_hits,
            pct(b.extra_damage, b.power_damage - b.extra_damage))
        if (b.on and b.on.kills or 0) > 0 then
            lines[#lines + 1] = mod:localize("blessing_kills", b.kills_decided or 0, b.on.kills)
        end
        shown = true
    end
    if (b.crit_rolls or 0) > 0 then
        lines[#lines + 1] = mod:localize("blessing_crits", math.max(0, b.crit_caused or 0), b.crit_rolls)
        shown = true
    end
    return shown
end

-- Said when a blessing had nothing to show for itself, so the row still tells the player whether it was worth
-- having. effect is what the blessing is for (see effect_of in the recorder); older runs don't have it.
local BLESSING_CATEGORIES = { reload = "bc_reload", handling = "bc_handling", movement = "bc_movement", stagger = "bc_stagger", cleave = "bc_cleave",
    suppression = "bc_suppression", defence = "bc_defence", heat = "bc_heat", reach = "bc_reach", other = "bc_other" }

local function verdict_lines(lines, b)
    local effect = b.effect
    if effect == "damage" then
        lines[#lines + 1] = mod:localize("blessing_no_damage")
    elseif effect == "crit" then
        lines[#lines + 1] = mod:localize("blessing_crits", math.max(0, b.crit_caused or 0), b.crit_rolls or 0)
    elseif effect then
        lines[#lines + 1] = mod:localize("blessing_utility", mod:localize(BLESSING_CATEGORIES[effect] or "bc_other"))
    end
end

local function blessing_lines(summary, slot, duration)
    local list = {}
    for _, b in pairs(summary.blessings or {}) do
        if b.slot == slot then list[#list + 1] = b end
    end
    if #list == 0 then return {} end
    table.sort(list, function(a, b) return (a.n or 0) < (b.n or 0) end)
    local function side(key, data)
        return mod:localize(key, data.hits, data.hits > 0 and data.damage / data.hits or 0, pct(data.crit_hits, data.crit_capable))
    end
    local lines = { mod:localize("blessings") }
    for _, b in ipairs(list) do
        lines[#lines + 1] = tostring(b.name)
        local procs = b.procs or 0
        -- A blessing with a lasting effect shows when it was on. One that fires in an instant, or never
        -- showed as on, shows how often the game ran it.
        if b.saves_ammo and (b.shots or 0) > 0 then
            -- What it did is in the shots: how many paid the reduced price, and the ammo that saved.
            lines[#lines + 1] = mod:localize("blessing_discounted", b.discounted, b.shots)
            lines[#lines + 1] = mod:localize("blessing_ammo_saved", b.ammo_saved, pct(b.ammo_saved, b.full_cost))
        elseif b.passive then
            -- Nothing switches it on or off, so there is nothing to say but what it added, or that it added nothing.
            if not effect_lines(lines, b) then verdict_lines(lines, b) end
            if procs > 0 then lines[#lines + 1] = mod:localize("blessing_triggered", procs) end
        elseif b.tracked ~= false and (b.activations > 0 or b.uptime > 0) then
            lines[#lines + 1] = mod:localize("blessing_active", b.activations, b.uptime, pct(b.uptime, duration), b.max_stacks)
            -- Hits with and without it aren't the same enemies, so their averages can't show what it
            -- did. The game's own damage calculation and crit roll, run again without it, can.
            if effect_lines(lines, b) then
                if not b.effect then
                    -- No hits without it (it was on for every swing) leaves nothing to compare
                    if b.off.hits > 0 then lines[#lines + 1] = side("blessing_without", b.off) end
                elseif b.on.hits + b.off.hits > 0 then
                    lines[#lines + 1] = mod:localize("blessing_coverage", b.on.hits, b.on.hits + b.off.hits)
                end
            elseif b.effect then
                verdict_lines(lines, b)
            else
                lines[#lines + 1] = side("blessing_with", b.on)
                lines[#lines + 1] = side("blessing_without", b.off)
            end
        elseif procs > 0 or (b.power_hits or 0) > 0 then
            local extra = {}
            local added = effect_lines(extra, b)
            if (b.vented or 0) > 0 then
                lines[#lines + 1] = mod:localize(b.vent_kind == "peril" and "blessing_triggered_peril" or "blessing_triggered_heat", procs, 100 * b.vented)
            elseif (b.ammo_gained or 0) > 0 then
                lines[#lines + 1] = mod:localize("blessing_triggered_ammo", procs, b.ammo_gained)
            elseif (b.toughness or 0) > 0 then
                lines[#lines + 1] = mod:localize("blessing_triggered_toughness", procs, b.toughness)
            elseif (b.shots_avoided or 0) > 0 then
                lines[#lines + 1] = mod:localize("blessing_triggered_avoided", procs, b.shots_avoided)
            elseif added or b.effect == "damage" or not b.effect then
                lines[#lines + 1] = mod:localize("blessing_triggered", procs)
            else
                -- A custom effect the mod has no counter for: say that, so "triggered" isn't read as "helped"
                lines[#lines + 1] = mod:localize("blessing_unmeasured", procs)
            end
            for _, line in ipairs(extra) do lines[#lines + 1] = line end
            if not added and b.effect == "damage" then verdict_lines(lines, b) end
        else
            lines[#lines + 1] = mod:localize("blessing_never_triggered")
        end
    end
    return lines
end

local function add_split(lines, text, separator)
    for part in text:gmatch(separator) do lines[#lines + 1] = (part:gsub("^%s+", "")) end
end

-- A weapon: its name (the mark is part of it), then its blessings and perks, one a line.
local function add_weapon(lines, label_key, start, key)
    local title = start[key .. "_title"]
    if not title then return end
    if #lines > 0 then lines[#lines + 1] = "" end
    lines[#lines + 1] = mod:localize(label_key, title)
    add_split(lines, (start[key .. "_blessings_text"] or "") .. "|" .. (start[key .. "_perks_text"] or ""), "[^|]+")
end

-- The curios' main stats. Runs saved before gear names were recorded have none.
local function add_curios(lines, start)
    local mains = {}
    for n = 1, 3 do
        local text = start["attachment_" .. n .. "_main"]
        if text then mains[#mains + 1] = text end
    end
    if #mains == 0 then return end
    if #lines > 0 then lines[#lines + 1] = "" end
    lines[#lines + 1] = mod:localize("setup_curios")
    for _, text in ipairs(mains) do lines[#lines + 1] = text end
end

local function dodge_lines(s)
    return mod:localize("line_dodges", s.dodges, s.dodges_useful, s.dodges - s.dodges_useful),
        mod:localize("line_successful_dodges", s.successful_dodges, s.successful_dodges_other),
        mod:localize("line_shots_dodged", s.shots_dodged, s.shots_dodged_other)
end

local function block_lines(s)
    return mod:localize("line_blocks", s.blocks, s.blocks_useful, s.blocks - s.blocks_useful),
        mod:localize("line_attacks_blocked", s.attacks_blocked, s.perfect_blocks, s.blocks_broken)
end

local function is_drill(start)
    return start.drill ~= nil
end

local function header_text(start)
    if is_drill(start) then
        return string.format("%s  |  %s  |  %s  |  %s", tostring(start.drill_name), tostring(start.boost_name), tostring(start.difficulty_name), hostility_text(start.hostile))
    end
    return string.format("%s  |  %s", mod:localize("report_recording"), tostring(start.mission_name or start.mission))
end

local function result_text(run)
    local s = totals(run.summary)
    if not run.finished then return mod:localize("result_unfinished", s.duration) end
    return mod:localize("result_after", end_reason_text(run.summary.reason), s.duration)
end

local function kills_text(start, s)
    return start.target_count and string.format("%d / %d", s.kills, start.target_count) or string.format("%d", s.kills)
end

local function build_pages(run)
    local start, summary = run.start, run.summary
    local s = totals(summary)
    local previous = summary.vs
    local drill = is_drill(start)
    -- Passive enemies never attack, so every dodge and block would look wasted.
    local under_attack = start.hostile or not drill
    local duration = s.duration
    local dps = duration > 0 and s.damage / duration or 0
    local active = summary.first_hit_t and summary.last_hit_t and (summary.last_hit_t - summary.first_hit_t) or 0
    local active_dps = active > 0 and s.damage / active or 0
    local ammo_line = s.ammo_spent > 0 and mod:localize("line_ammo", s.ammo_spent, s.ranged_damage / s.ammo_spent)
    local toughness_line = summary.toughness_lost and mod:localize("line_toughness", s.toughness_lost, s.toughness_breaks)

    local function change(text) return previous and mod:localize("vs_last", text) or "" end
    local last_tile = under_attack and summary.toughness_lost
        and { label = mod:localize("tile_toughness_lost"), value = string.format("%.0f", s.toughness_lost),
            change = change(previous and string.format("%+.0f", s.toughness_lost - (previous.toughness_lost or 0))) }
        or { label = mod:localize("tile_damage"), value = string.format("%.0f", s.damage), change = change(previous and percent_change(s.damage, previous.damage)) }

    local function kind_line(name, kind)
        return mod:localize("line_kind", name, s[kind .. "_damage"],
            pct(s[kind .. "_crit_hits"], s[kind .. "_crit_capable"]), pct(s[kind .. "_weakspot_hits"], s[kind .. "_crit_capable"]))
    end
    local summary_left = {
        mod:localize("line_damage", s.damage),
        mod:localize("line_dps_hitting", active_dps),
        kind_line(mod:localize("attack_ranged"), "ranged"),
        kind_line(mod:localize("attack_melee"), "melee"),
    }
    if s.other_hits > 0 then
        summary_left[#summary_left + 1] = mod:localize("line_other", s.other_damage)
    end
    if ammo_line then summary_left[#summary_left + 1] = ammo_line end
    if s.kills_unresolved > 0 then summary_left[#summary_left + 1] = mod:localize("line_unresolved", s.kills_unresolved) end
    local summary_right = {}
    if under_attack then
        summary_right = { mod:localize("line_hits_taken", s.hits_taken) }
        if toughness_line then summary_right[#summary_right + 1] = toughness_line end
        summary_right[#summary_right + 1] = mod:localize("line_health_lost", s.health_lost)
    end
    if previous then
        summary_right[#summary_right + 1] = mod:localize("line_ammo_vs_last", s.ammo_spent - previous.ammo_spent)
    end
    if start.hosted == false then summary_right[#summary_right + 1] = mod:localize("note_live_estimate") end

    local function offense_left(kind)
        local function get(name) return s[kind .. "_" .. name] end
        local first_t = summary[kind .. "_first_t"]
        local kind_active = first_t and (get("last_t") - first_t) or 0
        local left = {
            mod:localize("line_damage_share", get("damage"), pct(get("damage"), s.damage)),
            mod:localize("line_dps", duration > 0 and get("damage") / duration or 0),
            mod:localize("line_dps_hitting", kind_active > 0 and get("damage") / kind_active or 0),
            mod:localize("line_overkill", get("raw_damage") - get("damage")),
            mod:localize("line_kills", get("kills")),
        }
        if first_t then left[#left + 1] = mod:localize("line_first_hit", first_t) end
        return left
    end

    -- One tab per kind: crit and weakspot rates never mix ranged and melee.
    local function offense_page(kind, right, extra_left, extra_right)
        local function get(name) return s[kind .. "_" .. name] end
        local left = offense_left(kind)
        for _, line in ipairs(extra_left or {}) do left[#left + 1] = line end
        right[#right + 1] = mod:localize("line_hits", get("hits"))
        right[#right + 1] = mod:localize("line_crits", get("crit_hits"), get("crit_capable"), pct(get("crit_hits"), get("crit_capable")))
        right[#right + 1] = mod:localize("line_weakspots", get("weakspot_hits"), get("crit_capable"), pct(get("weakspot_hits"), get("crit_capable")))
        right[#right + 1] = mod:localize("line_crit_rolls", get("crits"), get("rolls"), get("expected"))
        -- The blessings go in whichever column has more room, after a blank line if that still fits
        local block = extra_right or {}
        if #block > 0 then
            local into = #left < #right and left or right
            if #into + 1 + #block <= DETAIL_LINES then into[#into + 1] = "" end
            for _, line in ipairs(block) do into[#into + 1] = line end
        end
        return page(left, right, DETAIL_LINES)
    end
    local ranged_right = { mod:localize("line_shots", s.shots) }
    if ammo_line then ranged_right[2] = ammo_line end
    local ranged_blessings = blessing_lines(summary, "secondary", duration)

    -- Runs saved before swings were recorded have none.
    local swing_lines = {}
    for _, swing in ipairs(SWINGS) do
        local data = summary.by_swing and summary.by_swing[swing]
        if data then
            if #swing_lines == 0 then swing_lines = { "", mod:localize("by_swing") } end
            swing_lines[#swing_lines + 1] = mod:localize("row_attack", mod:localize(SWING_NAMES[swing]), data.damage, data.hits, pct(data.damage, s.melee_damage))
            swing_lines[#swing_lines + 1] = mod:localize("row_swing_rates", pct(data.crit_hits or 0, data.crit_capable or 0), pct(data.weakspot_hits or 0, data.crit_capable or 0))
        end
    end
    if #swing_lines > 0 then
        swing_lines[#swing_lines + 1] = ""
        swing_lines[#swing_lines + 1] = mod:localize("note_swing_special")
    end

    -- Other Offense can't crit, so it has no rates. Runs saved before sources were recorded have no rows.
    local other_right, other_hits = {}, 0
    for _, entry in ipairs(sorted_by_damage(summary.by_other)) do
        if #other_right == 0 then other_right[1] = mod:localize("by_source") end
        -- A burn tick is shared between the sources that lit the enemy, so a source's hits can be a fraction.
        local hits = math.floor(entry.data.hits + 0.5)
        other_right[#other_right + 1] = mod:localize("row_attack", other_source_name(entry.key, entry.data), entry.data.damage, hits, pct(entry.data.damage, s.other_damage))
        other_hits = other_hits + hits
    end

    local attacks_lines = { mod:localize("by_attack") }
    local function add_attack(name, damage, hits)
        if hits > 0 then attacks_lines[#attacks_lines + 1] = mod:localize("row_attack", name, damage, hits, pct(damage, s.damage)) end
    end
    add_attack(mod:localize("attack_ranged"), s.ranged_damage, s.ranged_hits)
    add_attack(mod:localize("attack_melee"), s.melee_damage, s.melee_hits)
    add_attack(mod:localize("report_tab_other"), s.other_damage, summary.by_other and other_hits or s.other_hits)
    local enemies_lines = { mod:localize("by_enemy") }
    for _, entry in ipairs(sorted_by_damage(summary.by_breed)) do
        enemies_lines[#enemies_lines + 1] = mod:localize("row_enemy",
            mod.breed_display_name(entry.key), entry.data.damage, entry.data.kills)
        enemies_lines[#enemies_lines + 1] = armor_row(entry.data.armor)
    end

    local setup_left = {}
    if drill then
        setup_left = {
            mod:localize("setup_wave", tostring(start.drill_name)),
            mod:localize("setup_boost", tostring(start.boost_name)),
            mod:localize("setup_difficulty", tostring(start.difficulty_name)),
            mod:localize("setup_enemies", hostility_text(start.hostile)),
            mod:localize("setup_time_limit", start.time_limit or 0),
        }
    else
        setup_left[1] = mod:localize("setup_mission", tostring(start.mission_name or start.mission))
    end
    if (start.coherency or "") ~= "" then
        setup_left[#setup_left + 1] = ""
        setup_left[#setup_left + 1] = mod:localize("coherency")
        add_split(setup_left, start.coherency, "[^,]+")
    end
    if (summary.state or "") ~= "" then
        setup_left[#setup_left + 1] = ""
        setup_left[#setup_left + 1] = mod:localize("build_state")
        add_split(setup_left, summary.state, "[^,]+")
    end
    local setup_right = {
        mod:localize("setup_character", tostring(start.character), tostring(start.class_name or start.class), tostring(start.preset_slot or "?")),
        mod:localize("setup_date", tostring(start.date)),
    }
    if start.spawns then
        setup_right[#setup_right + 1] = ""
        setup_right[#setup_right + 1] = mod:localize("custom_wave")
        add_split(setup_right, start.spawns, "[^,]+")
    end
    add_weapon(setup_left, "setup_melee", start, "primary")
    add_curios(setup_left, start)
    add_weapon(setup_right, "setup_ranged", start, "secondary")
    local havoc = summary.havoc or start.havoc or ""
    if havoc ~= "" then
        setup_right[#setup_right + 1] = ""
        setup_right[#setup_right + 1] = mod:localize("difficulty_havoc")
        add_split(setup_right, havoc, "[^,]+")
    end

    local pages = {
        is_drill = drill,
        header = header_text(start),
        result = result_text(run) .. ((start.label or "") ~= "" and ("  |  " .. start.label) or ""),
        tiles = {
            { label = mod:localize("tile_dps"), value = string.format("%.0f", dps), change = change(previous and percent_change(dps, previous.dps)) },
            { label = mod:localize("tile_time"), value = string.format("%.1fs", duration), change = change(previous and string.format("%+.1fs", duration - previous.duration)) },
            { label = mod:localize("tile_kills"), value = kills_text(start, s), change = "" },
            last_tile,
        },
        summary = page(summary_left, summary_right, SUMMARY_LINES),
        ranged = offense_page("ranged", ranged_right, nil, ranged_blessings),
        melee = offense_page("melee", { mod:localize("line_swings", s.melee_rolls) }, swing_lines, blessing_lines(summary, "primary", duration)),
        other = page(offense_left("other"), other_right, DETAIL_LINES),
        breakdown = page(attacks_lines, enemies_lines, DETAIL_LINES),
        setup = page(setup_left, setup_right, DETAIL_LINES),
    }
    if under_attack then
        local defense_left = { mod:localize("line_hits_taken", s.hits_taken) }
        -- A client never sees damage before toughness.
        if summary.incoming then defense_left[#defense_left + 1] = mod:localize("line_incoming", s.incoming) end
        defense_left[#defense_left + 1] = mod:localize("line_health_lost", s.health_lost)
        -- A client isn't told these, and older runs don't have them.
        if summary.corruption_taken then
            defense_left[#defense_left + 1] = mod:localize("line_corruption_taken", summary.corruption_taken)
            defense_left[#defense_left + 1] = mod:localize("line_biggest_hit", summary.biggest_hit)
        end
        defense_left[#defense_left + 1] = mod:localize("note_corruption")
        defense_left[#defense_left + 1] = mod:localize("note_wounds_1")
        defense_left[#defense_left + 1] = mod:localize("note_wounds_2")
        local defense_right = {}
        if toughness_line then
            defense_right[1] = toughness_line
            defense_right[2] = mod:localize("line_toughness_regained", s.toughness_regained)
        end
        if summary.toughness_incoming then
            defense_right[#defense_right + 1] = mod:localize("line_toughness_reduced",
                s.toughness_incoming - s.toughness_taken, pct(s.toughness_incoming - s.toughness_taken, s.toughness_incoming))
        end
        -- Whether a dodge or block helped is only worked out while recording, so a run
        -- rebuilt after a crash doesn't have these.
        if summary.dodges_useful then
            local dodges, successful_dodges, shots_dodged = dodge_lines(s)
            local blocks, attacks_blocked = block_lines(s)
            for _, line in ipairs({ "", dodges, successful_dodges, shots_dodged, "", mod:localize("note_reciprocity"), mod:localize("note_shots"), mod:localize("note_useful") }) do
                defense_left[#defense_left + 1] = line
            end
            for _, line in ipairs({ "", blocks, attacks_blocked, "", mod:localize("note_perfect_1"), mod:localize("note_perfect_2"), mod:localize("note_broken") }) do
                defense_right[#defense_right + 1] = line
            end
        end
        pages.defense = page(defense_left, defense_right, DETAIL_LINES)
    end
    return pages
end

-- The report as one block of text, for la_debug.log.
local function build_text(run)
    local start, summary = run.start, run.summary
    local s = totals(summary)
    local active = summary.first_hit_t and summary.last_hit_t and (summary.last_hit_t - summary.first_hit_t) or 0
    local lines = {
        header_text(start),
        result_text(run),
        "",
        "Kills: " .. kills_text(start, s),
        string.format("Damage: %.0f  (%.0f DPS, %.0f DPS while hitting)",
            s.damage, s.duration > 0 and s.damage / s.duration or 0, active > 0 and s.damage / active or 0),
        string.format("Overkill: %.0f  (not counted in Damage)", s.raw_damage - s.damage),
        string.format("Shots: %d   Swings: %d   Hits: %d   Other hits: %d", s.shots, s.melee_rolls, s.ranged_hits + s.melee_hits, s.other_hits),
        string.format("Ammo spent: %d  (%.1f damage per ammo)",
            s.ammo_spent, s.ammo_spent > 0 and s.ranged_damage / s.ammo_spent or 0),
        string.format("Ranged crits: %d (%s)   Weakspots: %d (%s)   Rolls: %d / %d  (expected %.1f)",
            s.ranged_crit_hits, pct(s.ranged_crit_hits, s.ranged_crit_capable), s.ranged_weakspot_hits, pct(s.ranged_weakspot_hits, s.ranged_crit_capable),
            s.ranged_crits, s.ranged_rolls, s.ranged_expected),
        string.format("Melee crits: %d (%s)   Weakspots: %d (%s)   Rolls: %d / %d  (expected %.1f)",
            s.melee_crit_hits, pct(s.melee_crit_hits, s.melee_crit_capable), s.melee_weakspot_hits, pct(s.melee_weakspot_hits, s.melee_crit_capable),
            s.melee_crits, s.melee_rolls, s.melee_expected),
    }
    if start.hostile or not is_drill(start) then
        lines[#lines + 1] = ""
        lines[#lines + 1] = string.format("Hits taken: %d   Incoming damage: %.0f", s.hits_taken, s.incoming)
        lines[#lines + 1] = string.format("Toughness lost: %.0f   Regained: %.0f   Breaks: %d",
            s.toughness_lost, s.toughness_regained, s.toughness_breaks)
        lines[#lines + 1] = string.format("Toughness damage reduced: %.0f (%s)",
            s.toughness_incoming - s.toughness_taken, pct(s.toughness_incoming - s.toughness_taken, s.toughness_incoming))
        lines[#lines + 1] = string.format("Health lost: %.0f", s.health_lost)
        if summary.corruption_taken then
            lines[#lines + 1] = string.format("Corruption taken: %.0f   Biggest hit: %.0f", summary.corruption_taken, summary.biggest_hit)
        end
        local dodges, successful_dodges, shots_dodged = dodge_lines(s)
        local blocks, attacks_blocked = block_lines(s)
        lines[#lines + 1] = dodges .. "   " .. successful_dodges .. "   " .. shots_dodged
        lines[#lines + 1] = blocks .. "   " .. attacks_blocked
    end
    local havoc = summary.havoc or start.havoc or ""
    if (start.coherency or "") ~= "" then table.insert(lines, 2, "Coherency: " .. start.coherency) end
    if havoc ~= "" then table.insert(lines, 2, "Havoc: " .. havoc) end
    if (summary.state or "") ~= "" then table.insert(lines, 2, "Build state: " .. summary.state) end
    if (start.label or "") ~= "" then table.insert(lines, 2, "Label: " .. start.label) end
    if summary.first_hit_t then
        lines[#lines + 1] = string.format("First hit at %.1fs", summary.first_hit_t)
    end

    for _, swing in ipairs(SWINGS) do
        local data = summary.by_swing and summary.by_swing[swing]
        if data then
            lines[#lines + 1] = string.format("Melee %s: %.0f damage, %d hits, %s crits, %s weakspots", swing, data.damage, data.hits,
                pct(data.crit_hits or 0, data.crit_capable or 0), pct(data.weakspot_hits or 0, data.crit_capable or 0))
        end
    end

    for _, b in pairs(summary.blessings or {}) do
        lines[#lines + 1] = string.format("Blessing %s (%s): active %d times, %.1fs; on %d hits %.0f damage; off %d hits %.0f damage",
            tostring(b.name), b.slot, b.activations, b.uptime, b.on.hits, b.on.damage, b.off.hits, b.off.damage)
    end

    for _, entry in ipairs(sorted_by_damage(summary.by_other)) do
        lines[#lines + 1] = string.format("Other %s: %.0f damage, %d hits, %d kills", entry.key, entry.data.damage, entry.data.hits, entry.data.kills)
    end

    local attacks = sorted_by_damage(summary.by_attack)
    if #attacks > 0 then lines[#lines + 1] = "" end
    for _, entry in ipairs(attacks) do
        lines[#lines + 1] = string.format("%s: %.0f damage, %d hits (%s)",
            entry.key, entry.data.damage, entry.data.hits, pct(entry.data.damage, s.damage))
    end

    local previous = summary.vs
    if previous then
        local dps = s.duration > 0 and s.damage / s.duration or 0
        lines[#lines + 1] = ""
        lines[#lines + 1] = string.format("Vs previous run: DPS %s, Damage %s, Time %+.1fs, Ammo %+d",
            percent_change(dps, previous.dps), percent_change(s.damage, previous.damage),
            s.duration - previous.duration, s.ammo_spent - previous.ammo_spent)
    end
    return table.concat(lines, "\n")
end

-- The pages for any run, without making it the last report. History uses this.
function mod.report_pages(run)
    return build_pages(run)
end

-- A run that just ended becomes the last report.
function mod.report_publish(run)
    last_report_pages = build_pages(run)
    last_report = build_text(run)
    mod.dlog("report:\n%s", last_report)
end

-- Two lines for the History list: when, who and what, then how it went.
function mod.report_row(entry)
    local start, summary = entry.start, entry.summary
    local what = is_drill(start)
        and string.format("%s, %s", tostring(start.drill_name), tostring(start.difficulty_name))
        or tostring(start.mission_name or start.mission)
    local who = string.format("%s (%s)", tostring(start.character), tostring(start.class_name or start.class))
    local parts = {}
    if summary then
        local s = totals(summary)
        parts[#parts + 1] = string.format("%.0f %s", s.duration > 0 and s.damage / s.duration or 0, mod:localize("tile_dps"))
        parts[#parts + 1] = string.format("%s %s", kills_text(start, s), mod:localize("tile_kills"))
        parts[#parts + 1] = string.format("%.1fs", s.duration)
    else
        parts[#parts + 1] = mod:localize("history_unfinished")
    end
    if (start.label or "") ~= "" then parts[#parts + 1] = start.label end
    return string.format("%s  |  %s  |  %s\n%s", tostring(start.date or entry.name):sub(1, 16), who, what, table.concat(parts, "  |  "))
end
