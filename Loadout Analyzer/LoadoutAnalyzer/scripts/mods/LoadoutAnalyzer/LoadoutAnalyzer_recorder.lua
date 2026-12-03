local mod = get_mod("LoadoutAnalyzer")

-- ---------------------------------------------------------------------------
-- Gameplay recorder. Started from the mod window, and the engine behind drills.
--
-- Writes one JSONL file per recording, <mod folder>/la_rec_<time>_<class>.jsonl,
-- flushing every event so a crash or quit loses nothing. While not recording,
-- every handler returns after one table lookup (rec.active).
--
-- Events (all carry t = seconds since start, seq):
--   start      build snapshot: class, preset slot, talents, weapons/blessings/perks
--   build_state what Build State applied to a drill: text
--   crit_roll  one per crit roll: the chance the engine used, whether it crit
--   shot       one per ammo spend: clip/reserve after
--   hit        one per damage event to a target: dmg (health removed), raw (before
--              overkill), crit, weakspot, hit_kind (ranged / melee / other), can_crit,
--              armor (ranged and melee hits only), swing (melee only: light / heavy / special / other)
--   hit_taken  one per attack on the player: dmg (the game's damage_dealt: health plus corruption,
--              toughness not included), through (landed despite a raised block), and when hosted
--              health (removed from the bar) and corr (corruption added)
--   dodge      one per dodge roll started
--   dodged     one per successful melee dodge: dodge_type, atk (hosted), by_roll (client)
--   shot_dodged one per shot that passed through the player: by_roll
--   block_up   one per block raised
--   blocked    one per attack blocked: perfect, broken, atk
--   buff       add / stack / remove of the local player's buffs
--   summary    totals, incl. expected-vs-actual crits (written on stop). With the start line, it's
--              all a report needs: see LoadoutAnalyzer_report.lua. Drills and recordings share this.
--
-- Handlers are registered from LoadoutAnalyzer.lua. They target the concrete action
-- classes: subclasses copy parent methods when the class is created, so a hook
-- on ActionWeaponBase would never fire for ActionShootHitScan / ActionSweep.
--
-- Hosted (the Psykhanium) and client (a live mission on Fatshark's server) see different
-- things. Crits rolled, shots, dodges started and blocks raised are predicted locally, so
-- they're the same in both. Everything else happens on the server, and a client only gets:
--   - hit reports by RPC, later than the shot, in batches. A kill can arrive without its target.
--   - enemy health and its own toughness by network sync, which can lag those reports.
--   - the dodge success sounds instead of the proc events.
--   - no damage before toughness, so incoming and toughness_taken only exist when hosted.
-- ---------------------------------------------------------------------------

-- ActionChainLightning, ActionSpawnProjectile, ActionWeaponThrow and ActionExplosion are the
-- force staffs and thrown weapons. ActionFlamerGas* are the flamers, ActionMeleeExplosive the
-- exploding melee weapons.
mod.REC_CRIT_CLASSES = {
    "ActionShootHitScan", "ActionShootPellets", "ActionShootProjectile", "ActionFlamerGas", "ActionFlamerGasBurst",
    "ActionSweep", "ActionMeleeExplosive",
    "ActionChainLightning", "ActionSpawnProjectile", "ActionWeaponThrow", "ActionExplosion",
}
mod.REC_AMMO_CLASSES = { "ActionShootHitScan", "ActionShootPellets", "ActionShootProjectile", "ActionFlamerGas", "ActionFlamerGasBurst" }

-- Buff template names containing any of these are not logged (fire once at spawn).
local BUFF_IGNORE = { "_node_buff_" }
local AMMO_SLOTS = { "slot_primary", "slot_secondary" }
local IS_AMMO_SLOT = { slot_primary = true, slot_secondary = true }
-- Dodge types that don't come from a dodge roll. The rest, and no type at all, credit the latest roll.
local NOT_A_DODGE_ROLL = { slide = true, buff = true }
-- The sounds the server plays for a dodge that worked, which are all a client gets of it.
local DODGE_SOUNDS = {
    ["wwise/events/player/play_player_dodge_melee_success"] = "melee",
    ["wwise/events/player/play_player_dodge_melee_success_specials"] = "melee",
    ["wwise/events/player/play_player_dodge_ranged_success"] = "ranged",
}
-- A client hears the sound a round trip after the attack, so a roll this recent gets the credit.
local DODGE_CREDIT_WINDOW = 1
-- Attacks reported on the player that didn't land.
local NOT_A_HIT = { blocked = true, dodged = true, friendly_fire = true }
-- The game state is going away for these reasons, so the player's unit can't be read.
local LEFT_THE_GAME = { left_psykhanium = true, left_mission = true, exit = true }
-- Deaths that never get a report, such as a barrel with no attacker, drop off the end of this.
local MAX_UNREPORTED_DEATHS = 32

-- Sorting hits into ranged and melee, and which can crit. attack_type alone isn't enough
-- in either direction. The lists are from scoreboard-ii's audit of every Attack.execute
-- call (tracking/combat.lua), except that it also drops the Rumbler's direct hit.
local RANGED_ATTACKS = { ranged = true, arc = true, explosion = true }
-- The Force Sword's wind slash is tagged like a shout, but rolls a real crit.
local MELEE_PROFILES = { forcesword_force_slash_low = true, forcesword_force_slash_middle = true, forcesword_force_slash_high = true }
-- Grenades, and blessing explosions that use the grenade profile.
local THROWN_PATTERNS = { "grenade", "krak" }
local RUMBLER_IMPACT = "thumper_grenade_impact"
-- Always passed to Attack.execute with no crit: Smite, charges and dashes, and the
-- explosions when a shot runs out of penetration.
local NEVER_CRIT_PROFILES = {
    psyker_smite_kill = true, force_sword_push_followup_fling = true,
    ogryn_dodge_impact = true, adamant_charge_impact = true, ogryn_charge_impact = true,
    ogryn_charge_impact_damage = true, zealot_dash_impact = true,
    bolter_kill_explosion = true, bolter_stop_explosion = true,
    bolter_m2_kill_explosion = true, bolter_m2_stop_explosion = true,
    boltpistol_kill_explosion = true, boltpistol_stop_explosion = true,
    boltpistol_m2_kill_explosion = true, boltpistol_m2_stop_explosion = true,
    needlepistol_explosion_1 = true,
    close_light_plasma_demolition = true, light_plasma_demolition = true,
    close_light_plasma_demolition_p1_m2 = true, far_light_plasma_demolition_p1_m2 = true,
    close_charged_plasma_demolition_p1_m2 = true, far_charged_plasma_demolition_p1_m2 = true,
}

-- Sent as a ranged attack, but it isn't a shot: Brain Rupture is cast by the blitz, and by Kinetic
-- Flayer on a melee hit, a frame after the swing. Counted as a shot it inflates Ranged and credits
-- the ranged blessings, so it is Other Offense instead.
local NOT_A_SHOT = { psyker_smite_kill = true }

local function is_thrown(profile_name)
    if not profile_name or profile_name == RUMBLER_IMPACT then return false end
    for i = 1, #THROWN_PATTERNS do
        if profile_name:find(THROWN_PATTERNS[i], 1, true) then return true end
    end
    return false
end

-- Returns "ranged", "melee" or "other" (damage over time, grenades, shouts), and whether it can crit.
local function classify_hit(attack_type, profile_name)
    local kind = "other"
    if profile_name and profile_name:find("chordclaw", 1, true) then
        -- The Skitarius ability: a melee attack, but not the melee weapon, so Other Offense.
        return "other", false
    elseif attack_type == "melee" or MELEE_PROFILES[profile_name] then
        kind = "melee"
    elseif RANGED_ATTACKS[attack_type] and not is_thrown(profile_name) and not NOT_A_SHOT[profile_name] then
        kind = "ranged"
    end
    return kind, kind ~= "other" and not NEVER_CRIT_PROFILES[profile_name]
end

-- What the Other Offense tab groups hits under, from the names in the game's damage profile
-- templates. First match wins, so a shock grenade's stun ticks are Shock and a toxin grenade's
-- blast is Grenades. Anything else, like Smite, keeps its own profile name.
local OTHER_SOURCES = {
    { "brain_rupture", { "psyker_smite_kill" } },
    { "bleed", { "bleed" } },
    { "sonic_claw", { "chordclaw" } },
    { "soulblaze", { "warpfire" } },
    { "burn", { "burning" } },
    { "toxin", { "toxin", "toxic" } },
    { "shock", { "stun_interval", "shock", "chain_light" } },
    { "grenade", { "grenade", "krak" } },
}

function mod.rec_other_source(profile_name, attack_type)
    if not profile_name then return attack_type or "other" end
    for _, source in ipairs(OTHER_SOURCES) do
        for _, pattern in ipairs(source[2]) do
            if profile_name:find(pattern, 1, true) then return source[1] end
        end
    end
    return profile_name
end

local SWING_ACTION_KINDS = { sweep = true, melee_explosive = true }

local function action_is_special(name, action)
    local start_input = action.start_input
    return name:find("special", 1, true) ~= nil
        or (type(start_input) == "string" and start_input:find("special_action", 1, true) == 1)
end

-- The damage profiles an action can deal, and whether each needs the weapon's special active.
local function each_swing_profile(action, visit)
    local function visit_settings(settings)
        for key, profile in pairs(settings) do
            if type(key) == "string" and key:find("damage_profile", 1, true) == 1 and type(profile) == "table" and profile.name then
                visit(profile, key:find("special_active", 1, true) ~= nil)
            end
        end
    end
    local function visit_sticky(sticky, needs_active)
        local damage = sticky and sticky.damage
        if not damage then return end
        if damage.damage_profile then visit(damage.damage_profile, needs_active) end
        if damage.last_damage_profile then visit(damage.last_damage_profile, needs_active) end
    end
    visit_settings(action)
    for _, sweep in ipairs(action.sweeps or {}) do visit_settings(sweep) end
    visit_sticky(action.hit_stickyness_settings, false)
    visit_sticky(action.hit_stickyness_settings_special_active, true)
end

-- Profile names that only these weapons' special attacks and activated swings deal. A hit reports
-- its profile and not its action, so a profile an ordinary swing also uses stays light or heavy.
-- Ranged weapons' bashes and pistol whips have no attack strength, which marks them as special too.
function mod.rec_special_profiles(templates)
    local special, ordinary = {}, {}
    for _, template in ipairs(templates) do
        for name, action in pairs(template.actions or {}) do
            if type(action) == "table" and SWING_ACTION_KINDS[action.kind] then
                local is_special = action_is_special(name, action)
                each_swing_profile(action, function(profile, needs_active)
                    if is_special or needs_active or not profile.melee_attack_strength then
                        special[profile.name] = true
                    else
                        ordinary[profile.name] = true
                    end
                end)
            end
        end
    end
    for name in pairs(ordinary) do special[name] = nil end
    return special
end

-- Light and heavy are the game's own field, the one its heavy attack talents and blessings read.
-- Other is melee that isn't a swing, such as dashes and charges.
local function classify_swing(damage_profile, special_profiles)
    if not damage_profile then return "other" end
    if special_profiles[damage_profile.name] then return "special" end
    local strength = damage_profile.melee_attack_strength
    return (strength == "light" or strength == "heavy") and strength or "other"
end

local function new_kind_stats()
    return { hits = 0, crit_capable = 0, crit_hits = 0, weakspot_hits = 0, damage = 0, raw_damage = 0, kills = 0 }
end

local rec = mod:persistent_table("_la_rec")
rec.listener = rec.listener or {}
-- Hook wrappers check mod.rec_state.active before calling in, so an idle recorder
-- costs one table read per hooked event.
mod.rec_state = rec

local encode_value = mod.log_encode_value
local rec_io, rec_os = mod.raw_io, mod.raw_os
local LOG_DIR = "./../mods/LoadoutAnalyzer/"
mod.REC_DIR = LOG_DIR

local function local_player()
    local pm = Managers.player
    return pm and pm:local_player(1)
end

local function now()
    return Managers.time and Managers.time:has_timer("main") and Managers.time:time("main") or 0
end

local function emit(kind, fields)
    local file = rec.file
    if not file then return end
    rec.seq = rec.seq + 1
    local parts = {
        '{"t":', string.format("%.3f", now() - rec.t0),
        ',"seq":', tostring(rec.seq),
        ',"kind":"', kind, '"',
    }
    if fields then
        for k, v in pairs(fields) do
            parts[#parts + 1] = ',"' .. k .. '":' .. encode_value(v)
        end
    end
    parts[#parts + 1] = "}\n"
    local ok, err = pcall(function()
        file:write(table.concat(parts))
        file:flush()
    end)
    if not ok then
        mod:echo("%s", mod:localize("echo_rec_write_failed", tostring(err)))
        pcall(file.close, file)
        rec.file, rec.active = nil, false
    end
end

-- Clip plus reserve. A reload moves ammo between the two, so differences of this
-- total measure ammo actually spent, including the first shot after a reload.
local function slot_ammo_total(player_unit, slot)
    local Ammo = mod:original_require("scripts/utilities/ammo")
    local component = ScriptUnit.extension(player_unit, "unit_data_system"):read_component(slot)
    return Ammo.current_ammo_in_clips(component) + component.current_ammunition_reserve
end

local function reset_counters()
    rec.seq = 0
    rec.shot_seq = 0
    rec.ammo_spent = 0
    rec.last_total = {}
    rec.last_ammo_t = {}
    rec.last_kill_shot = 0
    rec.last_kill_ammo = 0
    rec.first_hit_t, rec.last_hit_t = nil, nil
    rec.unit_health = {}
    rec.burn, rec.burn_names = {}, {}
    rec.deaths_unreported, rec.kills_reported = {}, {}
    rec.last_dodge_t, rec.last_block_t, rec.last_dodge_at = nil, nil, nil
    rec.dodge_open, rec.block_open, rec.sprint_dodge = false, false, false
    rec.last_toughness_damage = nil
    rec.pending_taken = nil
    rec.s = {
        rolls = 0, crits = 0, expected = 0,
        ranged_rolls = 0, ranged_crits = 0, ranged_expected = 0,
        melee_rolls = 0, melee_crits = 0, melee_expected = 0,
        hits = 0, damage = 0, raw_damage = 0, kills = 0, kills_unresolved = 0, shots = 0,
        ranged = new_kind_stats(), melee = new_kind_stats(), other = new_kind_stats(),
        buff_events = 0,
        hits_taken = 0, health_lost = 0, corruption_taken = 0, biggest_hit = 0,
        incoming = 0, toughness_incoming = 0, toughness_lost = 0, toughness_taken = 0, toughness_breaks = 0,
        dodges = 0, dodges_useful = 0, successful_dodges = 0, successful_dodges_other = 0, shots_dodged = 0, shots_dodged_other = 0,
        blocks = 0, blocks_useful = 0, attacks_blocked = 0, perfect_blocks = 0, blocks_broken = 0,
        by_attack = {}, by_breed = {}, by_swing = {}, by_other = {},
    }
end
if not rec.s then reset_counters() end

-- ------------------------------------------------------------------ snapshot

local function field(item, name)
    local ok, v = pcall(function() return item[name] end)
    return ok and v or nil
end

local function short_id(id)
    return type(id) == "string" and id:match("([^/]+)$") or tostring(id)
end

local function list_ids(entries)
    if type(entries) ~= "table" then return "" end
    local out = {}
    for i = 1, #entries do
        local e = entries[i]
        out[#out + 1] = short_id(type(e) == "table" and e.id or e) .. (type(e) == "table" and e.rarity and ("@" .. e.rarity) or "")
    end
    return table.concat(out, ",")
end

-- Names the report shows for a slot's gear, in the player's language. Each is saved in the start line
-- (the report reads only saved lines): "<slot>_title" for a weapon, "<slot>_blessings_text" and
-- "<slot>_perks_text" separated by "|", and "attachment_N_main" for a curio's main stat.
local ROMAN = { "I", "II", "III", "IV", "V" }

local function plain_text(text)
    if type(text) ~= "string" or text == "" or text:sub(1, 1) == "<" then return nil end
    return (text:gsub("{#[^}]*}", ""))
end

local function localized_text(key)
    if type(key) ~= "string" or key == "" then return nil end
    local ok, text = pcall(Localize, key)
    return ok and plain_text(text) or nil
end

-- "Name IV" for a blessing, the stat line ("+5% Toughness") for a perk, which has no name of its own.
local function trait_texts(entries, definitions, with_name)
    local out = {}
    if type(entries) ~= "table" then return out end
    local Items = mod:original_require("scripts/utilities/items")
    for i = 1, #entries do
        local entry = entries[i]
        local definition = type(entry) == "table" and entry.id and definitions[entry.id]
        if definition then
            local text
            if with_name then
                local name = localized_text(definition.display_name)
                text = name and (name .. (entry.rarity and ROMAN[entry.rarity] and (" " .. ROMAN[entry.rarity]) or ""))
            else
                local ok, described = pcall(Items.trait_description, definition, entry.rarity, entry.value)
                text = ok and plain_text(described) or nil
                text = text or localized_text(definition.display_name)
            end
            if text then out[#out + 1] = (text:gsub("|", "/")) end
        end
    end
    return out
end

local function add_gear_texts(snap, profile)
    local ok, err = pcall(function()
        local MasterItems = mod:original_require("scripts/backend/master_items")
        local definitions = MasterItems.get_cached()
        for _, slot in ipairs({ "slot_primary", "slot_secondary" }) do
            local item = profile.loadout and profile.loadout[slot]
            if item then
                local key = slot:gsub("^slot_", "")
                snap[key .. "_title"] = localized_text(field(item, "display_name"))
                snap[key .. "_blessings_text"] = table.concat(trait_texts(field(item, "traits"), definitions, true), "|")
                snap[key .. "_perks_text"] = table.concat(trait_texts(field(item, "perks"), definitions, false), "|")
            end
        end
        -- A curio's main stat is its innate trait, the first one, with the value it rolled.
        for n = 1, 3 do
            local item = profile.loadout and profile.loadout["slot_attachment_" .. n]
            local traits = item and field(item, "traits")
            local first = type(traits) == "table" and traits[1]
            if first then
                local main = trait_texts({ first }, definitions, false)[1]
                snap["attachment_" .. n .. "_main"] = main
            end
        end
    end)
    if not ok then mod.dlog("reading gear names failed: %s", tostring(err)) end
end

local function build_snapshot(player)
    local snap = {}
    local profile = player:profile()
    if profile then
        snap.class = profile.archetype and profile.archetype.name
        if snap.class then snap.class_name = mod.game_text("loc_class_" .. snap.class .. "_name", snap.class) end
        snap.character = profile.name
        local talents = {}
        for name in pairs(profile.talents or {}) do talents[#talents + 1] = name end
        table.sort(talents)
        snap.talents = table.concat(talents, ",")
        for _, slot in ipairs({ "slot_primary", "slot_secondary", "slot_attachment_1", "slot_attachment_2", "slot_attachment_3" }) do
            local item = profile.loadout and profile.loadout[slot]
            if item then
                local key = slot:gsub("^slot_", "")
                snap[key] = field(item, "name") and short_id(field(item, "name"))
                snap[key .. "_blessings"] = list_ids(field(item, "traits"))
                snap[key .. "_perks"] = list_ids(field(item, "perks"))
            end
        end
    end
    if profile then add_gear_texts(snap, profile) end
    -- Which saved preset is active (the number the user calls "slot N").
    local ok, slot_number = pcall(function()
        local data = Managers.save:character_data(player:character_id())
        local active = data and data.active_profile_preset_id
        for i, preset in ipairs(data and data.profile_presets or {}) do
            if preset.id == active then return i end
        end
    end)
    snap.preset_slot = ok and slot_number or nil
    local ok_m, mission = pcall(function() return Managers.state.mission:mission_name() end)
    snap.mission = ok_m and mission or nil
    if snap.mission then
        local MissionTemplates = mod:original_require("scripts/settings/mission/mission_templates")
        local template = MissionTemplates[snap.mission]
        snap.mission_name = template and mod.game_text(template.mission_name, snap.mission) or snap.mission
    end
    return snap
end

-- ------------------------------------------------------------------ handlers

-- Runs a handler so its errors can't reach the game function being observed.
function mod.rec_call(name, ...)
    mod.guard(name, mod[name], ...)
end

-- Called from the hook on CriticalStrike.is_critical_strike with the arguments of the game's own roll
-- and its result. The roll is a pure function of the chance, the player's counter and the seed, so
-- it is kept for rec_on_crit_roll, which runs just after in the same call and knows whose roll it was.
function mod.rec_on_crit_flip(func, chance, prd_state, seed, crit)
    rec.last_flip = { func = func, chance = chance, prd = prd_state, seed = seed, crit = crit }
end

-- Rolls the same dice again at the chance without each crit-chance blessing's share: same seed, same
-- counter, so the answer is what the game would have rolled. A crit that only the lower chance misses
-- is one the blessing caused. (A few go the other way, because the counter changes the odds of a
-- lower chance, and those are taken off.) Not for guaranteed crits or a chance already capped at 1.
local function attribute_crit(flip, chance, kind, guaranteed)
    if not flip or guaranteed or chance >= 1 or math.abs(flip.chance - chance) > 0.0051 then return end
    local extra = kind == "melee" and "melee_critical_strike_chance" or "ranged_critical_strike_chance"
    for _, b in ipairs(rec.blessings or {}) do
        local c = b.contribution and ((b.contribution.critical_strike_chance or 0) + (b.contribution[extra] or 0)) or 0
        if c ~= 0 then
            local lowered = math.max(0, math.floor((chance - c) * 100 + 0.5) / 100)
            local ok, without = pcall(flip.func, lowered, flip.prd, flip.seed)
            if ok then
                b.crit_rolls = b.crit_rolls + 1
                if flip.crit and not without then
                    b.crit_caused = b.crit_caused + 1
                elseif without and not flip.crit then
                    b.crit_caused = b.crit_caused - 1
                end
            end
        end
    end
end

function mod.rec_on_crit_roll(self, is_melee, is_ranged, action_auto_crit, should_crit)
    local flip = rec.last_flip
    rec.last_flip = nil
    if not rec.active then return end
    local player = local_player()
    if self._player ~= player then return end
    -- The game doesn't roll for abilities and blitz, but this hook still sees the call.
    if not IS_AMMO_SLOT[self._inventory_component.wielded_slot] then return end

    local comp = self._critical_strike_component
    if not comp then return end

    -- A correction from the server replays rolls that were already counted. The seed can't
    -- tell them apart, because a guaranteed crit doesn't advance it.
    if self._unit_data_extension.is_resimulating then return end

    local CriticalStrike = mod:original_require("scripts/utilities/attack/critical_strike")
    local buff_ext = self._buff_extension
    local handling = self._weapon_extension:weapon_handling_template() or {}
    local guaranteed = action_auto_crit or should_crit or buff_ext:has_keyword("guaranteed_critical_strike")
        or (is_ranged and buff_ext:has_keyword("guaranteed_ranged_critical_strike"))
        or (is_melee and buff_ext:has_keyword("guaranteed_melee_critical_strike"))
    local prevented = buff_ext:has_keyword("prevent_critical_strike")
    local chance = prevented and 0 or guaranteed and 1 or CriticalStrike.chance(player, handling, is_ranged, is_melee, false)
    local crit = comp.is_active and true or false

    attribute_crit(flip, chance, is_melee and "melee" or "ranged", guaranteed or prevented)

    local stats = buff_ext:stat_buffs()
    local s = rec.s
    s.rolls, s.crits, s.expected = s.rolls + 1, s.crits + (crit and 1 or 0), s.expected + chance
    local kind = is_melee and "melee" or "ranged"
    s[kind .. "_rolls"] = s[kind .. "_rolls"] + 1
    s[kind .. "_crits"] = s[kind .. "_crits"] + (crit and 1 or 0)
    s[kind .. "_expected"] = s[kind .. "_expected"] + chance

    emit("crit_roll", {
        weapon = self._weapon_template and self._weapon_template.name,
        atk = kind,
        chance = chance,
        crit = crit,
        guaranteed = guaranteed or nil,
        stat = stats.critical_strike_chance,
        kind_stat = is_melee and stats.melee_critical_strike_chance or stats.ranged_critical_strike_chance,
        handling = handling.critical_strike and handling.critical_strike.chance_modifier or 0,
        prd = comp.prd_state,
    })
end

function mod.rec_on_ammo(self, dt, t, charge_level, fire_config)
    if not rec.active then return end
    local player = local_player()
    if self._player ~= player then return end

    local slot = self._inventory_component and self._inventory_component.wielded_slot
    -- Abilities and blitz can shoot too, but have no ammo and aren't weapon shots.
    if not IS_AMMO_SLOT[slot] then return end
    -- A correction from the server replays ticks that were already counted, oldest first.
    if rec.last_ammo_t[slot] and t <= rec.last_ammo_t[slot] then return end
    rec.last_ammo_t[slot] = t

    local total = slot_ammo_total(player.player_unit, slot)
    local prev = rec.last_total[slot]
    local spent = (prev and prev > total) and (prev - total) or 0
    rec.last_total[slot] = total
    rec.ammo_spent = rec.ammo_spent + spent
    rec.shot_seq = rec.shot_seq + 1
    rec.s.shots = rec.s.shots + 1

    mod.rec_blessing_shot(self, slot, charge_level or 0, spent)

    emit("shot", {
        n = rec.shot_seq,
        weapon = self._weapon_template and self._weapon_template.name,
        clip = self:_current_ammo(fire_config),
        reserve = self:_current_ammunition_reserve(),
        spent = spent,
    })
end

-- Armor is new to this path and reads game internals, so a failure costs the armor and not the hit.
local function read_armor(read, ...)
    local ok, armor = pcall(read, ...)
    if ok then return armor or "unknown" end
    if not rec.armor_error_logged then
        rec.armor_error_logged = true
        mod.dlog("reading armor failed: %s", tostring(armor))
    end
    return "unknown"
end

-- Which armor the hit landed on. The report has no hit zone in it. When hosted, the game has just
-- stored the zone on the enemy, the same value its own damage indicator reads, and Armor.armor_type
-- is what the damage calculation used. A client is never told the zone, so it only names armor
-- that every zone with this hit's weakspot result agrees on.
local function hit_armor(unit, breed, attack_type, hit_weakspot, player_unit)
    local Armor = mod:original_require("scripts/utilities/attack/armor")
    if rec.is_host then
        local health_extension = ScriptUnit.has_extension(unit, "health_system")
        return Armor.armor_type(unit, breed, health_extension and health_extension:last_hit_zone_name(), attack_type)
    end
    local player_buffs = ScriptUnit.has_extension(player_unit, "buff_system")
    -- Hive Scum's buff makes any zone a weakspot hit, so the result says nothing about the zone.
    local any_zone = player_buffs and player_buffs:has_keyword("guaranteed_weakspot_on_hit")
    local weakspots = breed.hit_zone_weakspot_types or {}
    local found
    for _, zone in ipairs(breed.hit_zones or {}) do
        local weakspot_type = weakspots[zone.name]
        local is_weakspot = weakspot_type ~= nil and weakspot_type ~= "shield"
        if any_zone or is_weakspot == (hit_weakspot and true or false) then
            local armor = Armor.armor_type(unit, breed, zone.name, attack_type)
            if found and found ~= armor then return "unknown" end
            found = armor
        end
    end
    return found
end

-- A minion's death on the server, sent to a client before or after the report of the hit that
-- killed it. If the death comes first, that report can arrive with no target (see
-- _process_attack_result), so keep what the report will need.
function mod.rec_on_minion_set_dead(_, unit, _, hit_zone_name, damage_profile_name)
    if rec.is_host then return end
    if rec.kills_reported[unit] then
        rec.kills_reported[unit] = nil
        return
    end
    local Breed = mod:original_require("scripts/utilities/breed")
    local breed = Breed.unit_breed_or_nil(unit)
    local health_extension = ScriptUnit.has_extension(unit, "health_system")
    local pending = rec.deaths_unreported
    pending[#pending + 1] = {
        unit = unit,
        profile = damage_profile_name,
        breed = breed and breed.name,
        health = rec.unit_health[unit] or health_extension and health_extension:max_health(),
        -- The only place a client is told the zone. The kill's report may come with no unit to read.
        armor = breed and breed.name and read_armor(function()
            return mod:original_require("scripts/utilities/attack/armor").armor_type(unit, breed, hit_zone_name)
        end),
    }
    if #pending > MAX_UNREPORTED_DEATHS then table.remove(pending, 1) end
end

-- Pairs a kill report with its death, oldest first. Runs for every player's kills, so a
-- teammate's kill can't be mistaken for one of ours.
local function claim_death(unit, profile_name)
    local pending = rec.deaths_unreported
    for i = 1, #pending do
        local death = pending[i]
        if (unit and death.unit == unit) or (not unit and death.profile == profile_name) then
            return table.remove(pending, i)
        end
    end
    if unit then rec.kills_reported[unit] = true end
end

-- The game reports damage before overkill, so a 2000 damage shot on a 150 health target
-- would count as 2000. Returns the health that actually came off.
local function health_removed(unit, raw, death)
    if not unit then
        return death and death.health and math.min(raw, death.health) or raw
    end
    local health_extension = ScriptUnit.has_extension(unit, "health_system")
    if not health_extension then return raw end
    local remaining = health_extension:current_health()
    if rec.is_host then
        -- Health is exact here, and also catches the game capping the damage a boss can take.
        local before = rec.unit_health[unit] or health_extension:max_health()
        rec.unit_health[unit] = remaining
        return math.min(raw, math.max(0, before - remaining))
    end
    -- Synced health can lag the report, and a shotgun's pellets all read the same value, so the
    -- change in it can't be used. It's only trusted downward, which picks up teammates' damage.
    local before = math.min(rec.unit_health[unit] or math.huge, remaining + raw, health_extension:max_health())
    local dealt = math.min(raw, before)
    rec.unit_health[unit] = math.max(0, math.min(before - dealt, remaining))
    return dealt
end

-- ---------------------------------------------------------------- burn (Soulblaze) sources
-- Every source of the warp fire debuff uses the one buff, and the game keeps a single instance per
-- enemy with a stack count, so a tick can't say who lit the enemy. The stacks are followed as they are
-- added instead: a stack that comes with a weapon's item belongs to that weapon (the staff's flames,
-- a blessing like Blazing Spirit), and one without belongs to the Soulblaze talents. Each tick's damage
-- is then split by how many of the enemy's stacks each source holds. Stacks fall off oldest first.
local BURN_BUFF = "warp_fire"
local BURN_TALENTS = "soulblaze"

-- The source from the name/value arguments given to the game's add call, and the item if any.
local function burn_source(...)
    for i = 1, select("#", ...) - 1, 2 do
        if select(i, ...) == "source_item" then
            local item = select(i + 1, ...)
            local slots = item and field(item, "slots")
            local slot = type(slots) == "table" and slots[1]
            return slot and ("burn_" .. (tostring(slot):gsub("^slot_", ""))) or "burn_weapon", item
        end
    end
    return BURN_TALENTS
end

local function item_name(item)
    local name = field(item, "display_name")
    local ok, text = pcall(Localize, name)
    if ok and type(text) == "string" and not text:find("^<") then return text end
    return field(item, "name") and short_id(field(item, "name")) or "?"
end

-- Called after a warp fire stack is added to an enemy.
function mod.rec_on_burn_added(self, ...)
    local unit = self._unit
    if not unit then return end
    local count = self:current_stacks(BURN_BUFF)
    local queue = rec.burn[unit]
    if not queue then
        queue = {}
        rec.burn[unit] = queue
    end
    local key, item = burn_source(...)
    if item and not rec.burn_names[key] then rec.burn_names[key] = item_name(item) end
    while #queue > count do table.remove(queue, 1) end
    for _ = #queue + 1, count do queue[#queue + 1] = key end
end

-- { { key, share, main }, ... } for a tick on this enemy, or nil when no stack was seen being added.
local function burn_split(unit, killed)
    local queue = rec.burn[unit]
    if not queue or #queue == 0 then return nil end
    local extension = not killed and ScriptUnit.has_extension(unit, "buff_system")
    local count = extension and extension:current_stacks(BURN_BUFF) or #queue
    if count > 0 then
        while #queue > count do table.remove(queue, 1) end
        for _ = #queue + 1, count do queue[#queue + 1] = BURN_TALENTS end
    end
    local counts, keys = {}, {}
    for _, key in ipairs(queue) do
        if not counts[key] then
            counts[key] = 0
            keys[#keys + 1] = key
        end
        counts[key] = counts[key] + 1
    end
    table.sort(keys)
    local parts, main = {}, nil
    for _, key in ipairs(keys) do
        parts[#parts + 1] = { key = key, share = counts[key] / #queue }
        if not main or counts[key] > counts[main.key] then main = parts[#parts] end
    end
    main.main = true
    if killed then rec.burn[unit] = nil end
    return parts
end

function mod.rec_on_hit(self, damage_profile, attacked_unit, attacking_unit, attack_direction, hit_world_position,
        hit_weakspot, damage, attack_result, attack_type, damage_efficiency, is_critical_strike)
    if not rec.active then return end
    local player = local_player()
    if not player then return end
    local s = rec.s
    local raw = damage or 0
    local killed = attack_result == "died"
    local profile_name = damage_profile and damage_profile.name
    local death = killed and not rec.is_host and claim_death(attacked_unit, profile_name) or nil
    if attacked_unit == player.player_unit then
        -- raw is the game's damage_dealt: health plus corruption. Both are the same bar, and on
        -- clean health the health part already covers the corruption, so a host adds what was
        -- really removed. A client is only sent raw.
        local taken = rec.pending_taken
        rec.pending_taken = nil
        -- The game reports an attack that lands on a raised block as blocked too. A truly
        -- blocked attack never reaches the calculation that sets taken.
        local through = attack_result == "blocked" and (taken or raw > 0 or (damage_profile and damage_profile.unblockable)) and true or nil
        if through or not NOT_A_HIT[attack_result] then s.hits_taken = s.hits_taken + 1 end
        s.health_lost = s.health_lost + (taken and taken.health or raw)
        if taken then s.corruption_taken = s.corruption_taken + taken.corruption end
        if attack_result == "toughness_broken" and not rec.is_host then
            s.toughness_breaks = s.toughness_breaks + 1
        end
        emit("hit_taken", { dmg = raw, res = attack_result, atk = attack_type, through = through,
            health = taken and taken.health, corr = taken and taken.corruption })
        return
    end
    -- A drill is solo and offline, so anything that hurts its enemies counts as the player's: a burn
    -- tick whose source unit is gone, for one, still has to count as the kill it made.
    if attacking_unit ~= player.player_unit and not (rec.targets and rec.targets[attacked_unit]) then return end
    -- The game's calculation for this hit, made just before the report. Taken now so that a hit that
    -- is skipped below can't leave it for the next one.
    local calc = rec.pending_calc
    rec.pending_calc = nil
    if calc and calc.target ~= attacked_unit then calc = nil end
    -- A drill only counts its own enemies, not the arena's stock ones.
    if rec.targets and not rec.targets[attacked_unit] then return end

    local Breed = mod:original_require("scripts/utilities/breed")
    local breed = attacked_unit and Breed.unit_breed_or_nil(attacked_unit)
    local breed_name = breed and breed.name or death and death.breed or "unknown"
    -- Teammates and props: kept in the file, because a shot through a teammate is worth
    -- knowing, but they aren't damage to enemies. No target at all means a dead minion.
    if attacked_unit and not Breed.is_minion(breed) then
        emit("hit", { shot = rec.shot_seq, breed = breed_name, atk = attack_type, res = attack_result, dmg = 0, raw = raw, prof = profile_name, not_enemy = true })
        return
    end
    if killed and rec.credited and attacked_unit then rec.credited[attacked_unit] = true end
    if killed and breed_name == "unknown" then s.kills_unresolved = s.kills_unresolved + 1 end

    local dealt = health_removed(attacked_unit, raw, death)

    s.hits = s.hits + 1
    s.damage = s.damage + dealt
    s.raw_damage = s.raw_damage + raw

    local t = now() - rec.t0
    rec.first_hit_t = rec.first_hit_t or t
    rec.last_hit_t = t

    local kind, can_crit = classify_hit(attack_type, profile_name)
    local by_kind = s[kind]
    by_kind.hits = by_kind.hits + 1
    by_kind.damage = by_kind.damage + dealt
    by_kind.raw_damage = by_kind.raw_damage + raw
    by_kind.first_t = by_kind.first_t or t
    by_kind.last_t = t
    if killed then by_kind.kills = by_kind.kills + 1 end
    -- Rates only count hits that could have crit and did damage, so they can't be diluted.
    if can_crit and dealt > 0 then
        by_kind.crit_capable = by_kind.crit_capable + 1
        if is_critical_strike then by_kind.crit_hits = by_kind.crit_hits + 1 end
        if hit_weakspot then by_kind.weakspot_hits = by_kind.weakspot_hits + 1 end
    end

    local swing, burn
    if kind == "melee" then
        swing = classify_swing(damage_profile, rec.special_profiles or {})
        local by_swing = s.by_swing[swing] or { hits = 0, damage = 0, kills = 0, crit_capable = 0, crit_hits = 0, weakspot_hits = 0 }
        s.by_swing[swing] = by_swing
        by_swing.hits, by_swing.damage = by_swing.hits + 1, by_swing.damage + dealt
        if killed then by_swing.kills = by_swing.kills + 1 end
        if can_crit and dealt > 0 then
            by_swing.crit_capable = by_swing.crit_capable + 1
            if is_critical_strike then by_swing.crit_hits = by_swing.crit_hits + 1 end
            if hit_weakspot then by_swing.weakspot_hits = by_swing.weakspot_hits + 1 end
        end
    end

    local attack_key = attack_type or "other"
    local by_attack = s.by_attack[attack_key] or { hits = 0, damage = 0 }
    s.by_attack[attack_key] = by_attack
    by_attack.hits, by_attack.damage = by_attack.hits + 1, by_attack.damage + dealt

    -- Only what did something: pushes and shouts stagger for no damage, and would bury the rest.
    if kind == "other" and (dealt > 0 or killed) then
        local source = mod.rec_other_source(profile_name, attack_type)
        local function credit(key, hits, damage, kills)
            local by_other = s.by_other[key] or { hits = 0, damage = 0, kills = 0 }
            s.by_other[key] = by_other
            by_other.weapon = by_other.weapon or rec.burn_names[key]
            by_other.hits, by_other.damage = by_other.hits + hits, by_other.damage + damage
            by_other.kills = by_other.kills + kills
        end
        local parts = source == "soulblaze" and attacked_unit and burn_split(attacked_unit, killed)
        if parts then
            burn = {}
            for _, part in ipairs(parts) do
                burn[part.key] = part.share
                credit(part.key, part.share, dealt * part.share, part.main and killed and 1 or 0)
            end
        else
            credit(source, 1, dealt, killed and 1 or 0)
        end
    end

    local by_breed = s.by_breed[breed_name] or { hits = 0, damage = 0, kills = 0 }
    s.by_breed[breed_name] = by_breed
    by_breed.hits, by_breed.damage = by_breed.hits + 1, by_breed.damage + dealt
    if killed then by_breed.kills = by_breed.kills + 1 end

    -- Weapon hits only: a bleed's ticks have no hit zone, and would bury the hits the player aimed.
    local armor
    if kind ~= "other" then
        armor = death and death.armor
            or (attacked_unit and breed and read_armor(hit_armor, attacked_unit, breed, attack_type, hit_weakspot, player.player_unit))
            or "unknown"
        by_breed.armor = by_breed.armor or {}
        by_breed.armor[armor] = (by_breed.armor[armor] or 0) + 1
    end

    if rec.blessings then
        mod.rec_blessing_hit(kind, dealt, killed, can_crit and dealt > 0, is_critical_strike, damage_profile, attacked_unit, hit_weakspot, attack_type, calc)
    end

    local fields = {
        shot = rec.shot_seq,
        breed = breed_name,
        atk = attack_type,
        res = attack_result,
        dmg = dealt,
        raw = raw,
        crit = is_critical_strike and true or false,
        ws = hit_weakspot and true or false,
        prof = profile_name,
        -- Not "kind": that's the event type, and a second one replaces it when the line is read.
        hit_kind = kind,
        can_crit = can_crit,
        armor = armor,
        swing = swing,
        burn = burn,
    }
    -- What the game's own calculation said for this hit, so it can be checked against dmg and raw: the
    -- damage it returned, and the share of it each blessing added (id -> fraction).
    if calc then
        fields.calc = calc.damage
        local shares
        for _, b in ipairs(rec.blessings or {}) do
            local fraction = calc.fractions[b]
            if fraction and fraction > 0 then
                shares = shares or {}
                shares[b.id] = fraction
            end
        end
        fields.bless = shares
    end
    if killed then
        s.kills = s.kills + 1
        fields.kill = true
        fields.shots_since_kill = rec.shot_seq - rec.last_kill_shot
        fields.ammo_since_kill = rec.ammo_spent - rec.last_kill_ammo
        rec.last_kill_shot, rec.last_kill_ammo = rec.shot_seq, rec.ammo_spent
    end
    emit("hit", fields)
end

-- A drill enemy found dead with no kill report at all (removed by the game, or a death that never
-- reached add_attack_result). Counted once, so the kills always add up to the enemies that died.
function mod.rec_unreported_kill(unit)
    if not rec.active or not rec.credited or rec.credited[unit] or not (rec.targets and rec.targets[unit]) then return end
    rec.credited[unit] = true
    local s = rec.s
    local breed_name = rec.target_breed[unit] or "unknown"
    s.kills = s.kills + 1
    local by_breed = s.by_breed[breed_name] or { hits = 0, damage = 0, kills = 0 }
    s.by_breed[breed_name] = by_breed
    by_breed.kills = by_breed.kills + 1
    mod.dlog("kill with no report counted: %s", breed_name)
end

-- Sees the game's own split of an attack on the player, which add_attack_result doesn't
-- get: damage is before toughness, toughness_damage is after every toughness modifier.
function mod.rec_on_attack_taken(damage, current_toughness_damage, toughness_damage, max_toughness, taken)
    if not rec.is_host then return end
    local s = rec.s
    s.incoming = s.incoming + damage
    s.biggest_hit = math.max(s.biggest_hit, damage)
    -- For the report of this attack, which comes straight after in the same call.
    rec.pending_taken = taken
    if toughness_damage <= 0 then return end
    local remaining = math.max(0, max_toughness - current_toughness_damage)
    s.toughness_incoming = s.toughness_incoming + damage
    s.toughness_taken = s.toughness_taken + toughness_damage
    s.toughness_lost = s.toughness_lost + math.min(toughness_damage, remaining)
    if remaining > 0 and toughness_damage >= remaining then
        s.toughness_breaks = s.toughness_breaks + 1
    end
end

-- Dodging and blocking: how often the player tried, and how often it stopped something. A
-- roll or raised block counts as useful once, however many attacks it stops.
function mod.rec_on_dodge_start(_, unit, _, t)
    local player = local_player()
    if not player or unit ~= player.player_unit then return end
    if rec.last_dodge_t and t <= rec.last_dodge_t then return end -- a correction replaying ticks
    rec.last_dodge_t = t
    rec.last_dodge_at = now()
    rec.s.dodges = rec.s.dodges + 1
    rec.dodge_open = true
    emit("dodge")
end

local function credit_dodge()
    if rec.dodge_open then
        rec.dodge_open = false
        rec.s.dodges_useful = rec.s.dodges_useful + 1
    end
end

-- A blessing that makes the player count as dodging ranged attacks (Ghost) gets the shot, when no roll,
-- slide or sprint was avoiding it. The game checks that keyword first, so while it is held it is what
-- decides the attack.
local function credit_ghost(buffs)
    if not rec.blessings or not buffs:has_keyword("count_as_dodge_vs_ranged") then return end
    for _, b in ipairs(rec.blessings) do
        if b.dodges_ranged then b.shots_avoided = b.shots_avoided + 1 end
    end
end

-- The same proc events talents listen to, so a successful dodge here is one that would
-- stack Reciprocity. Shots that hit-scan through a dodging player raise on_ranged_dodge
-- instead, which doesn't stack it, but the roll still avoided something.
function mod.rec_on_dodge_proc(self, event, params)
    if self._player ~= local_player() then return end
    local s = rec.s
    if event == "on_successful_dodge" then
        if params.attack_type == "ranged" and params.dodge_type == "buff" then credit_ghost(self) end
        s.successful_dodges = s.successful_dodges + 1
        if NOT_A_DODGE_ROLL[params.dodge_type] then
            s.successful_dodges_other = s.successful_dodges_other + 1
        else
            credit_dodge()
        end
        emit("dodged", { dodge_type = params.dodge_type, atk = params.attack_type })
    elseif event == "on_sprint_dodge" then
        rec.sprint_dodge = true -- the game raises on_ranged_dodge straight after, for the same shot
    elseif event == "on_ranged_dodge" then
        local movement = ScriptUnit.extension(self._unit, "unit_data_system"):read_component("movement_state")
        local by_roll = not rec.sprint_dodge and movement.is_dodging and movement.method ~= "sliding"
        if not by_roll and not rec.sprint_dodge and movement.method ~= "sliding" then credit_ghost(self) end
        rec.sprint_dodge = false
        s.shots_dodged = s.shots_dodged + 1
        if by_roll then
            credit_dodge()
        else
            s.shots_dodged_other = s.shots_dodged_other + 1
        end
        emit("shot_dodged", { by_roll = by_roll and true or false })
    end
end

-- A client's version of the above. The sound can't say how the attack was avoided, so a recent
-- roll gets the credit and anything else counts as a slide, sprint or buff.
function mod.rec_on_dodge_sound(self, _, _, event_id)
    if rec.is_host or self._player ~= local_player() then return end
    local kind = DODGE_SOUNDS[NetworkLookup.player_character_sounds[event_id]]
    if not kind then return end
    local s = rec.s
    local by_roll = rec.last_dodge_at ~= nil and now() - rec.last_dodge_at <= DODGE_CREDIT_WINDOW
    if by_roll then credit_dodge() end
    if kind == "melee" then
        s.successful_dodges = s.successful_dodges + 1
        if not by_roll then s.successful_dodges_other = s.successful_dodges_other + 1 end
        emit("dodged", { by_roll = by_roll })
    else
        s.shots_dodged = s.shots_dodged + 1
        if not by_roll then s.shots_dodged_other = s.shots_dodged_other + 1 end
        emit("shot_dodged", { by_roll = by_roll })
    end
end

-- Weapon charges and specials that happen to block aren't the player choosing to block, and
-- a block resumed after a shot isn't a new one. Attacks they stop still count as blocked.
function mod.rec_on_block_start(self, action_settings, t)
    if self._player ~= local_player() then return end
    if action_settings.kind == "block_windup" or action_settings.skip_update_perfect_blocking then return end
    if rec.last_block_t and t <= rec.last_block_t then return end -- a correction replaying ticks
    rec.last_block_t = t
    rec.s.blocks = rec.s.blocks + 1
    rec.block_open = true
    emit("block_up")
end

-- A block that's been lowered can't take credit for what a later charge or special stops.
function mod.rec_on_block_end(self)
    if self._player == local_player() then rec.block_open = false end
end

function mod.rec_on_attack_blocked(target_unit, _, _, block_broken, _, attack_type, _, is_perfect_block)
    local player = local_player()
    if not player or target_unit ~= player.player_unit then return end
    -- The server's message to a client leaves this out, but the client tracks its own window.
    if is_perfect_block == nil then
        is_perfect_block = ScriptUnit.extension(target_unit, "unit_data_system"):read_component("block").is_perfect_blocking
    end
    local s = rec.s
    s.attacks_blocked = s.attacks_blocked + 1
    if is_perfect_block then s.perfect_blocks = s.perfect_blocks + 1 end
    if block_broken then s.blocks_broken = s.blocks_broken + 1 end
    if rec.block_open then
        rec.block_open = false
        s.blocks_useful = s.blocks_useful + 1
    end
    emit("blocked", { perfect = is_perfect_block and true or false, broken = block_broken and true or false, atk = attack_type })
end

local function player_toughness_damage()
    local player = local_player()
    local unit = player and player.player_unit
    local toughness = unit and ALIVE[unit] and ScriptUnit.has_extension(unit, "toughness_system")
    return toughness and toughness:toughness_damage()
end

-- Once a frame. A client's attacks on the player happen on the server, so toughness lost is
-- whatever the synced value rises by. The last reading also serves when the unit is gone.
function mod.rec_update()
    if not rec.active then return end
    local toughness_damage = player_toughness_damage()
    if not toughness_damage then return end
    local last = rec.last_toughness_damage
    if not rec.is_host and last and toughness_damage > last then
        rec.s.toughness_lost = rec.s.toughness_lost + toughness_damage - last
    end
    rec.last_toughness_damage = toughness_damage
end

-- ----------------------------------------------------------------- buff events

local function buff_ignored(name)
    for i = 1, #BUFF_IGNORE do
        if name:find(BUFF_IGNORE[i], 1, true) then return true end
    end
    return false
end

-- Rounds in the clip, without the reserve: a blessing that moves ammo from the reserve changes only this.
local function slot_clip(slot)
    local player = local_player()
    local unit = player and player.player_unit
    if not unit or not ALIVE[unit] then return nil end
    local ok, clip = pcall(function()
        local Ammo = mod:original_require("scripts/utilities/ammo")
        return Ammo.current_ammo_in_clips(ScriptUnit.extension(unit, "unit_data_system"):read_component(slot))
    end)
    return ok and clip or nil
end

-- ---------------------------------------------------------------- blessings
-- Each weapon's blessings, resolved to the buffs they put on the player. Buff events can't say
-- when one is on: a stacking blessing's buff stays on the player at one baseline stack, and its
-- stacks are cleared with no event. So the blessing's own buff is asked every frame and at every hit,
-- the way the HUD does: get_hud_data says whether its icon is up and with how many stacks (for a
-- proc blessing, its child's stacks less the baseline one). A blessing with no icon falls back to its
-- child buff's stacks plus the template's stack_offset.
-- A blessing whose buff grants nothing while present (a toughness refund, say) happens in an
-- instant, and a blessing that acts on enemies leaves nothing on the player: neither can be tracked.

local BLESSING_SLOTS = { { slot = "slot_primary", name = "primary", kind = "melee" }, { slot = "slot_secondary", name = "secondary", kind = "ranged" } }
local GRANTS = { "stat_buffs", "conditional_stat_buffs", "keywords", "conditional_keywords", "stepped_stat_buffs", "lerped_stat_buffs", "conditional_lerped_stat_buffs" }
-- Where a template lists keywords it grants. Efficiency grants this one only while off cooldown.
local KEYWORD_LISTS = { "keywords", "conditional_keywords", "proc_keywords", "off_cooldown_keywords" }
local AMMO_SAVING_KEYWORD = "reduced_ammo_consumption"

local rules_cache
function mod.rules()
    if not rules_cache then
        local ok, rules = pcall(mod.io_dofile, mod, "LoadoutAnalyzer/scripts/mods/LoadoutAnalyzer/LoadoutAnalyzer_rules")
        rules_cache = ok and type(rules) == "table" and rules or {}
    end
    return rules_cache
end

function mod.rules_wielded_only()
    return mod.rules().wielded_only or {}
end

-- What a blessing is for, so the report can say so when it has nothing to measure. A stat the game's damage
-- calculation reads (the generated rules list them) means damage, which the calculation run again can measure;
-- a crit chance stat means crits, measured by rolling again. Anything else is a utility, named by the first
-- of these words in the stat or keyword. The first match wins, so the order matters.
local EFFECT_CATEGORIES = {
    { "suppression_dealt", "suppression" },
    { "count_as_dodge", "defence" }, { "immune", "defence" }, { "uninterruptible", "defence" }, { "block", "defence" }, { "toughness", "defence" },
    { "reload", "reload" },
    { "overheat", "heat" }, { "warp", "heat" }, { "peril", "heat" },
    { "hit_mass", "cleave" }, { "cleave", "cleave" }, { "ignore_armor", "cleave" },
    { "impact", "stagger" }, { "stagger", "stagger" },
    { "hipfire", "handling" }, { "alternate_fire", "handling" }, { "spread", "handling" }, { "recoil", "handling" }, { "sway", "handling" },
    { "fov", "handling" }, { "charge", "handling" }, { "attack_speed", "handling" }, { "wield", "handling" },
    { "movement", "movement" }, { "movespeed", "movement" }, { "sprint", "movement" }, { "dodge", "movement" }, { "slide", "movement" },
    { "chain_lightning", "reach" }, { "explosion", "reach" }, { "projectile", "reach" }, { "sticky", "reach" }, { "flanking", "reach" }, { "backstab", "reach" },
}

local function effect_of(names)
    local rules = mod.rules()
    local damage_stats, crit_stats = rules.damage_stats or {}, rules.crit_stats or {}
    local sorted = {}
    for name in pairs(names) do sorted[#sorted + 1] = name end
    table.sort(sorted)
    local crit, category
    for _, name in ipairs(sorted) do
        if damage_stats[name] then return "damage" end
        if crit_stats[name] then crit = true end
        if not category then
            for _, entry in ipairs(EFFECT_CATEGORIES) do
                if name:find(entry[1], 1, true) then category = entry[2] break end
            end
            category = category or "other"
        end
    end
    return crit and "crit" or category
end

local function blessing_effect_templates(trait_name)
    local WeaponTraitTemplates = mod:original_require("scripts/settings/equipment/weapon_traits/weapon_trait_templates")
    local BuffTemplates = mod:original_require("scripts/settings/buff/buff_templates")
    local definition = WeaponTraitTemplates[trait_name]
    local ConditionalFunctions = mod:original_require("scripts/settings/buff/helper_functions/conditional_functions")
    local effects, tracked, own, saves_ammo = {}, false, {}, false
    -- Many blessings test "weapon wielded" in a function of their own, which looks like any other condition
    -- once the game strips its source; the generated rules say which of them are only that.
    local wielded_only = mod.rules_wielded_only()
    -- Passive: nothing but stat buffs that hold whenever the weapon is wielded, so there is no state to
    -- track (Deadly Accurate). Any proc, child, stack, timer or other condition makes it stateful.
    local passive, stat_based = definition ~= nil, false
    local granted = {}
    for buff_name in pairs(definition and definition.buffs or {}) do
        own[buff_name] = true
        local parent = BuffTemplates[buff_name]
        -- A proc buff whose stat share holds whenever the weapon is out (Agile's weakspot damage, next to
        -- a proc that only refreshes dodges) is passive for what it adds; the procs are still counted.
        local plain = parent and (parent.class_name == nil or parent.class_name == "buff") and not parent.proc_events
        local proc_passive = parent and parent.class_name == "proc_buff" and parent.conditional_stat_buffs and not parent.stat_buffs
            and (parent.max_stacks or 1) <= 1 and not parent.stepped_stat_buffs and not parent.proc_stat_buffs
            and (parent.conditional_proc_func == nil or parent.conditional_proc_func == ConditionalFunctions.is_item_slot_wielded)
        if not (parent and (plain or proc_passive)
            and not parent.child_buff_template and not parent.update_func and not parent.duration
            and not parent.conditional_stat_buffs_funcs and not parent.conditional_keywords_funcs and not parent.lerped_stat_buffs and not parent.conditional_lerped_stat_buffs
            and (wielded_only[buff_name] or ((parent.conditional_stat_buffs_func == nil or parent.conditional_stat_buffs_func == ConditionalFunctions.is_item_slot_wielded)
                and (parent.conditional_keywords_func == nil or parent.conditional_keywords_func == ConditionalFunctions.is_item_slot_wielded)))
            and (parent.stat_buffs or parent.conditional_stat_buffs or parent.keywords or parent.conditional_keywords)) then
            passive = false
        end
        for _, list_name in ipairs(KEYWORD_LISTS) do
            for _, keyword in ipairs(parent and parent[list_name] or {}) do
                if keyword == AMMO_SAVING_KEYWORD then saves_ammo = true end
            end
        end
        local child_name = parent and parent.child_buff_template
        -- What the blessing grants is named by its buff and its child, whichever one holds the stats
        for _, source in ipairs({ parent or false, child_name and BuffTemplates[child_name] or false }) do
            if source then
                for _, key in ipairs({ "stat_buffs", "conditional_stat_buffs", "stepped_stat_buffs", "lerped_stat_buffs", "conditional_lerped_stat_buffs", "proc_stat_buffs" }) do
                    for stat in pairs(source[key] or {}) do granted[stat] = true end
                end
                for _, list_name in ipairs(KEYWORD_LISTS) do
                    for _, keyword in ipairs(source[list_name] or {}) do granted[keyword] = true end
                end
            end
        end
        local template = child_name and BuffTemplates[child_name] or parent
        if template then
            local name = child_name or buff_name
            effects[name] = template.stack_offset or 0
            for _, key in ipairs(GRANTS) do
                if template[key] ~= nil then tracked = true end
            end
            if template.stat_buffs or template.conditional_stat_buffs then stat_based = true end
        end
    end
    return effects, tracked, own, saves_ammo, passive, stat_based, effect_of(granted), granted.count_as_dodge_vs_ranged or granted.count_as_dodge_vs_all
end

local function new_side()
    return { hits = 0, damage = 0, kills = 0, crit_capable = 0, crit_hits = 0 }
end

-- A failure costs the blessing rows and not the recording.
local function read_blessings(player)
    local ok, list = pcall(function()
        local MasterItems = mod:original_require("scripts/backend/master_items")
        local definitions = MasterItems.get_cached()
        local loadout = player:profile().loadout
        local out = {}
        for _, slot in ipairs(BLESSING_SLOTS) do
            local item = loadout[slot.slot]
            local traits = item and field(item, "traits") or {}
            for i = 1, #traits do
                local id = traits[i].id
                local definition = id and definitions[id]
                if definition and definition.trait then
                    local effects, tracked, own, saves_ammo, passive, stat_based, effect, dodges_ranged = blessing_effect_templates(definition.trait)
                    local name
                    if definition.display_name then
                        local ok_name, text = pcall(Localize, definition.display_name)
                        name = ok_name and text or nil
                    end
                    out[#out + 1] = {
                        id = short_id(id), slot = slot.name, kind = slot.kind, name = name or short_id(id):gsub("_", " "),
                        effects = effects, own = own, tracked = tracked, saves_ammo = saves_ammo, passive = passive, stat_based = stat_based, effect = effect, dodges_ranged = dodges_ranged and true or false, shots_avoided = 0,
                        crit_rolls = 0, crit_caused = 0, kills_decided = 0, vented = 0, target_buffs = {},
                        shots = 0, discounted = 0, full_cost = 0, ammo_saved = 0,
                        active = false, since = nil, activations = 0, max_stacks = 0, uptime = 0, procs = 0, toughness = 0, ammo_gained = 0,
                        power_hits = 0, power_strength = 0, power_max = 0, extra_damage = 0, power_damage = 0,
                        on = new_side(), off = new_side(),
                    }
                end
            end
        end
        return out
    end)
    if ok then return list end
    mod.dlog("reading blessings failed: %s", tostring(list))
    return {}
end

-- A buff's own update ticks (Heatsink vents heat each second for three seconds) run outside any proc
-- hook, so the instances of the player's blessing buffs are wrapped once to say whose update is running.
local function mark_updates(instance, name)
    if rawget(instance, "_la_marked") then return end
    pcall(function()
        local original = instance.update
        instance._la_marked = true
        instance.update = function(self, ...)
            local previous = rec.in_buff
            rec.in_buff = name
            local function finish(ok, ...)
                rec.in_buff = previous
                if not ok then error((...), 0) end
                return ...
            end
            return finish(pcall(original, self, ...))
        end
    end)
end

-- Heat or peril a blessing's buff took off, seen as the game removes it. Called from the hooks on
-- Overheat.decrease_immediate and WarpCharge.decrease_immediate, only while a blessing's buff is running.
function mod.rec_on_vent(amount, kind)
    local name = rec.in_buff
    if not name or not rec.blessings or amount <= 0 then return end
    for _, b in ipairs(rec.blessings) do
        if b.own[name] or b.effects[name] then
            b.vented, b.vent_kind = b.vented + amount, kind
        end
    end
end

-- Reads which blessings are on right now, and counts each time one turns on.
local function poll_blessings(fixed_time)
    local list = rec.blessings
    if not list or #list == 0 then return end
    local player = local_player()
    local unit = player and player.player_unit
    local buff_extension = unit and ALIVE[unit] and ScriptUnit.has_extension(unit, "buff_system")
    if not buff_extension then return end
    local t = now() - rec.t0
    -- What the HUD shows is the game's own answer: the blessing's buff reports its stacks, and
    -- whether its icon is up. A blessing with no icon falls back to its buff's stacks past the offset.
    local instances = {}
    for _, instance in pairs(buff_extension._buffs_by_index) do
        instances[instance:template_name()] = instance
    end
    rec.blessing_instances, rec.blessing_buff_extension = instances, buff_extension
    for name in pairs(rec.blessing_buffs or {}) do
        if instances[name] then mark_updates(instances[name], name) end
    end
    -- Kept for the hits that follow: a hit is reported after the shot, by which time a blessing like
    -- Opening Salvo (on only before the first shot) has already switched off.
    local power_stats = {}
    local current = buff_extension:stat_buffs()
    for _, stat in ipairs(mod.REC_POWER_STATS) do power_stats[stat] = current[stat] end
    rec.power_stats = power_stats
    for _, b in ipairs(list) do
        local stacks, from_hud = 0, false
        for name in pairs(b.own) do
            local instance = instances[name]
            if instance then
                local ok, shown = pcall(function()
                    if not instance:has_hud() then return nil end
                    local data = instance:get_hud_data()
                    return (data.show and data.is_active) and data.stack_count or 0
                end)
                if ok and shown ~= nil then
                    from_hud = true
                    stacks = math.max(stacks, shown)
                end
            end
        end
        local contribution
        if b.passive then
            -- Nothing to switch on or off: it holds while the weapon is wielded.
            for name in pairs(b.own) do
                if instances[name] then stacks = 1 end
            end
            contribution = stacks > 0 and mod.rec_stat_contribution(b, fixed_time) or nil
        else
            if stacks == 0 and b.tracked then
                for name, offset in pairs(b.effects) do
                    local instance = instances[name]
                    if instance and not (b.own[name] and instance:has_hud()) then
                        stacks = math.max(stacks, instance:stack_count() + offset)
                    end
                end
            end
            if stacks > 0 and b.tracked then
                contribution = mod.rec_stat_contribution(b, fixed_time)
                -- A buff with no icon that is present may still be switched off by its condition. A stat
                -- buff is asked directly: it adds nothing while its condition or stacks say no.
                if not from_hud and b.stat_based and not contribution then stacks = 0 end
            end
        end
        if b.tracked then
            local active = stacks > 0
            if not b.passive then
                if active and not b.active then
                    b.activations, b.since = b.activations + 1, t
                elseif not active and b.active then
                    b.uptime, b.since = b.uptime + t - (b.since or t), nil
                end
            end
            b.active = active
            b.max_stacks = math.max(b.max_stacks, stacks)
            b.contribution = active and contribution or nil
        end
    end
end

-- Called by the hooks on every kind of proc buff, around the game's own proc handling. procced is
-- the game's record of the proc events that passed every check and ran the buff's effect, which is
-- the only trace an instant blessing leaves (Momentum's toughness refund has no buff and no icon).
-- A parent buff's clearing events are procs too, but they aren't the blessing firing. Anything the
-- player's toughness gained during the call is the buff's doing, because nothing else runs in it.
function mod.rec_on_proc(self, procced, before)
    if not procced or not before or not rec.blessings or self._player ~= local_player() then return end
    local name = self:template_name()
    local clears = self._template.clear_child_stacks_proc_events
    local count = 0
    for event, times in pairs(procced) do
        if not (clears and clears[event]) then count = count + times end
    end
    if count == 0 then return end
    local toughness_after = player_toughness_damage()
    local restored = before.toughness and toughness_after and before.toughness > toughness_after and before.toughness - toughness_after or 0
    local after_clip = before.slot and slot_clip(before.slot)
    local ammo = before.clip and after_clip and after_clip > before.clip and after_clip - before.clip or 0
    for _, b in ipairs(rec.blessings) do
        if b.own[name] or b.effects[name] then
            b.procs, b.toughness, b.ammo_gained = b.procs + count, b.toughness + restored, b.ammo_gained + ammo
        end
    end
end

-- Read before the game runs a blessing's buff, to see what the proc changed. Only the player's own
-- blessing buffs are read, because this runs for every proc buff. Ammo is read for the weapon's slot.
function mod.rec_proc_snapshot(self)
    local names = rec.blessing_buffs
    if not names or self._player ~= local_player() then return nil end
    local name = self:template_name()
    if not names[name] then return nil end
    local slot = "slot_" .. names[name]
    return { toughness = player_toughness_damage(), slot = slot, clip = slot_clip(slot) }
end

-- What the game would charge for this shot, worked out the way its _spend_ammunition does:
-- the action's usage (or the charge level's, for charged shots), doubled by double_ammo_consumption.
local function full_shot_cost(action, charge_level, buff_extension)
    local settings = action._action_settings
    local usage
    if settings.use_charge then
        local least, most = settings.ammunition_usage_min, settings.ammunition_usage_max
        if least and most then usage = math.floor(least + (most - least) * charge_level + 0.5) end
    else
        usage = settings.ammunition_usage
    end
    if not usage then return nil end
    if buff_extension:has_keyword("double_ammo_consumption") then usage = usage * 2 end
    return usage
end

-- Called after every shot with what it really cost. A shot is discounted when the game's
-- reduced_ammo_consumption keyword was on when it paid, which charges round(cost / 3). The keyword
-- is read straight after the spend, before the buff update that would start Efficiency's cooldown.
-- Without the keyword (a client may not have it) a shot that cost less than full price counts,
-- unless it emptied the clip, which caps what can be taken.
function mod.rec_blessing_shot(action, slot, charge_level, spent)
    local list = rec.blessings
    if not list then return end
    local ok, cost, discounted = pcall(function()
        local buff_extension = action._buff_extension
        local full = full_shot_cost(action, charge_level, buff_extension)
        if not full then return nil end
        local clip_left = action:_current_ammo()
        local cheap = buff_extension:has_keyword(AMMO_SAVING_KEYWORD) or (spent < full and clip_left > 0)
        return full, cheap
    end)
    if not ok or not cost then return end
    local name = slot:gsub("^slot_", "")
    for _, b in ipairs(list) do
        if b.saves_ammo and b.slot == name then
            b.shots, b.full_cost = b.shots + 1, b.full_cost + cost
            if discounted then
                b.discounted, b.ammo_saved = b.discounted + 1, b.ammo_saved + math.max(0, cost - spent)
            end
        end
    end
end

-- The stats the game adds up into a hit's power (PowerLevel.power_level_buff_modifier). Strength
-- blessings like Blaze Away, Thrust and Headtaker grant these.
mod.REC_POWER_STATS = {
    "power_level_modifier", "melee_power_level_modifier", "ranged_power_level_modifier", "melee_heavy_power_level_modifier",
    "weakspot_power_level_modifier", "melee_weakspot_power_modifier",
    "power_level_modifier_vs_aggroed_elites", "power_level_modifier_vs_aggroed_monsters",
}

-- The game's table of how each stat combines (additive, multiplicative, max).
local function stat_types()
    if not rec.stat_types then
        local ok, settings = pcall(function() return mod:original_require("scripts/settings/buff/buff_settings") end)
        rec.stat_types = ok and settings.stat_buff_types or {}
    end
    return rec.stat_types
end

-- What a blessing is adding to the player's stats, by stat. The game builds the stat table every fixed
-- frame by asking each buff to add its own share (_update_stat_buffs_and_keywords calls
-- update_stat_buffs), with its stacks, rarity override and conditions applied. Asking the same way
-- into an empty table gives that share. Additive stats start at 0 and multiplicative ones at 1.
-- Buffs also note what they changed in _modified_stats, which has to be a real table.
local function add_instance_share(found, instance, fixed_time)
    local types = stat_types()
    local function base_of(stat) return types[stat] == "multiplicative_multiplier" and 1 or 0 end
    local sink = setmetatable({ _modified_stats = {} }, { __index = function(_, stat) return base_of(stat) end })
    if pcall(instance.update_stat_buffs, instance, sink, fixed_time) then
        for stat, value in pairs(sink) do
            -- A max stat can't be taken back out of a total
            if stat ~= "_modified_stats" and type(value) == "number" and value ~= base_of(stat) and types[stat] ~= "max_value" then
                if types[stat] == "multiplicative_multiplier" then
                    found[stat] = (found[stat] or 1) * value
                else
                    found[stat] = (found[stat] or 0) + value
                end
            end
        end
    end
end

-- A buff a blessing put on an enemy, learned as the game adds it while the blessing's buff is running
-- (Shattering Impact's brittleness): hooked on the minion buff extension's add methods.
function mod.rec_on_target_buff(template_name)
    local name = rec.in_buff
    if not name or not rec.blessings then return end
    for _, b in ipairs(rec.blessings) do
        if b.own[name] or b.effects[name] then
            b.target_buffs[template_name] = true
            -- A debuff that changes a stat the damage calculation reads makes this a damage blessing
            if not b.effect or b.effect == "other" then
                local BuffTemplates = mod:original_require("scripts/settings/buff/buff_templates")
                local template = BuffTemplates[template_name]
                local damage_stats = mod.rules().damage_stats or {}
                for stat in pairs(template and template.stat_buffs or {}) do
                    if damage_stats[stat] then b.effect = "damage" end
                end
            end
            rec.target_names = rec.target_names or {}
            rec.target_names[template_name] = true
        end
    end
end

-- Called after an enemy's stat table is rebuilt, which the game does once a frame in its update. The
-- debuff's share is read now, the way the table was just built, because stacks added since aren't in
-- the table a hit is worked out with, and asking the live buff later would take out too much.
function mod.rec_on_minion_stats(self, t)
    local names, list = rec.target_names, rec.blessings
    if not names or not list then return end
    local shares
    local buffs = self._buffs
    for i = 1, #buffs do
        local instance = buffs[i]
        local name = instance and instance:template_name()
        if name and names[name] then
            for _, b in ipairs(list) do
                if b.target_buffs[name] then
                    shares = shares or {}
                    shares[b] = shares[b] or {}
                    add_instance_share(shares[b], instance, t)
                end
            end
        end
    end
    rec.target_shares = rec.target_shares or {}
    rec.target_shares[self._unit] = shares
end

function mod.rec_stat_contribution(b, fixed_time)
    local instances, found, seen, types = rec.blessing_instances, {}, {}, stat_types()
    fixed_time = fixed_time or FixedFrame and FixedFrame.get_latest_fixed_time() or 0
    local function base_of(stat) return types[stat] == "multiplicative_multiplier" and 1 or 0 end
    for _, names in ipairs({ b.own, b.effects }) do
        for name in pairs(names) do
            local instance = instances[name]
            if instance and not seen[name] then
                seen[name] = true
                add_instance_share(found, instance, fixed_time)
            end
        end
    end
    return next(found) and found or nil
end

-- A copy of the stat table with a blessing's share taken out of it.
local function without_contribution(stats, contribution)
    local types, copy = stat_types(), {}
    for key, value in pairs(stats) do copy[key] = value end
    for stat, value in pairs(contribution) do
        if types[stat] == "multiplicative_multiplier" then
            copy[stat] = (copy[stat] or 1) / value
        else
            copy[stat] = (copy[stat] or 1) - value
        end
    end
    return copy
end

-- Called after the game's own damage calculation for every hit by the player, with the exact
-- arguments it was given. The stat table in them (argument 18) is the one the damage was worked out
-- with, so running the same function again with a blessing's share taken out gives exactly the
-- damage the game would have done without it, whatever the blessing's stat, armor, crit and weakspot
-- included. The hit's report follows straight after and picks this up (see rec_blessing_hit).
local CALC_STATS, CALC_TARGET_STATS, CALC_TARGET, CALC_ATTACKER, CALC_OWNER = 18, 19, 30, 34, 35
function mod.rec_on_calculate(func, args, results)
    local list = rec.blessings
    local player = local_player()
    local unit = player and player.player_unit
    if not list or not unit or (args[CALC_ATTACKER] ~= unit and args[CALC_OWNER] ~= unit) then return end
    local damage = results[1]
    local fractions = {}
    if type(damage) == "number" and damage > 0 and type(args[CALC_STATS]) == "table" then
        for _, b in ipairs(list) do
            local shares = rec.target_shares and rec.target_shares[args[CALC_TARGET]]
            local theirs = shares and type(args[CALC_TARGET_STATS]) == "table" and shares[b] or nil
            if b.contribution or theirs then
                local altered = {}
                for i = 1, args.n do altered[i] = args[i] end
                if b.contribution then altered[CALC_STATS] = without_contribution(args[CALC_STATS], b.contribution) end
                if theirs then altered[CALC_TARGET_STATS] = without_contribution(args[CALC_TARGET_STATS], theirs) end
                local ok, without = pcall(func, unpack(altered, 1, args.n))
                if ok and type(without) == "number" then fractions[b] = math.max(0, (damage - without) / damage) end
            end
        end
    end
    rec.pending_calc = { target = args[CALC_TARGET], fractions = fractions, damage = type(damage) == "number" and damage or nil }
end

-- The game rebuilds the player's stat table every fixed frame, so the state read straight after is
-- the state any damage in the frames that follow is worked out with.
function mod.rec_on_stat_update(self, t)
    if rec.blessings and self._player == local_player() then poll_blessings(t) end
end

-- A hit's damage grows in step with its scaled power, which the game multiplies by the sum of the
-- power stats (damage_output has a minimum of 0, and finesse and armor work from the same base). So
-- running the game's own sum with the blessing's share taken out gives the damage it didn't have.
local function attribute_power(b, dealt, profile, target, weakspot, attack_type)
    local contribution = b.contribution
    if not contribution or not rec.power_stats then return end
    local PowerLevel = mod:original_require("scripts/utilities/attack/power_level")
    local stats = rec.power_stats
    local player_unit = local_player().player_unit
    local with = PowerLevel.power_level_buff_modifier(stats, attack_type, weakspot, player_unit, target, profile)
    local without_stats = {}
    for key, value in pairs(stats) do without_stats[key] = value end
    for stat, value in pairs(contribution) do without_stats[stat] = (without_stats[stat] or 1) - value end
    local without = PowerLevel.power_level_buff_modifier(without_stats, attack_type, weakspot, player_unit, target, profile)
    if with <= without or without <= 0 then return end
    b.power_hits = b.power_hits + 1
    b.power_strength = b.power_strength + (with - without)
    b.power_max = math.max(b.power_max, with - without)
    b.extra_damage = b.extra_damage + dealt * (1 - without / with)
    b.power_damage = b.power_damage + dealt
end

local function boost(b, extra, dealt, strength)
    b.power_hits = b.power_hits + 1
    b.power_strength = b.power_strength + strength
    b.power_max = math.max(b.power_max, strength)
    b.extra_damage = b.extra_damage + extra
    b.power_damage = b.power_damage + dealt
end

-- How much of the power stats a blessing adds, for the Strength row.
local function power_strength(contribution)
    local total = 0
    for _, stat in ipairs(mod.REC_POWER_STATS) do total = total + (contribution[stat] or 0) end
    return total
end

-- Which hits a blessing was on for, and what they did. Melee blessings only see melee hits
-- and ranged ones ranged hits, so each row compares like with like. calc is what the game's own
-- damage calculation gave for this hit (rec_on_calculate): exact, and only a host runs it. Without it
-- (a client) the damage is estimated from the power sum.
-- Credits a hit with what the game's calculation says the blessing added to it. A kill's overkill isn't health
-- taken: it removed what was left, less what it would have removed without the blessing (capped the same way).
local function credit_hit(b, calc, dealt, killed, strength)
    local fraction = calc.fractions[b]
    if not (fraction and fraction > 0) then return false end
    local without = calc.damage and calc.damage * (1 - fraction)
    local extra = killed and without and dealt - math.min(dealt, without) or dealt * fraction
    boost(b, extra, dealt, strength)
    -- A kill the shot wouldn't have made without it
    if killed and without and without < dealt - 0.01 then b.kills_decided = b.kills_decided + 1 end
    return true
end

function mod.rec_blessing_hit(kind, dealt, killed, crit_capable, is_crit, profile, target, weakspot, attack_type, calc)
    -- The blessing's state is what the game's last stat update produced, which is what this hit's
    -- damage was worked out with. Reading it now would miss a blessing the shot itself used up.
    if not rec.blessing_instances then poll_blessings() end
    for _, b in ipairs(rec.blessings) do
        if b.kind == kind and b.tracked then
            local side = b.active and b.on or b.off
            side.hits, side.damage = side.hits + 1, side.damage + dealt
            if killed then side.kills = side.kills + 1 end
            if crit_capable then
                side.crit_capable = side.crit_capable + 1
                if is_crit then side.crit_hits = side.crit_hits + 1 end
            end
            if b.active and dealt > 0 and b.contribution then
                if calc then
                    credit_hit(b, calc, dealt, killed, power_strength(b.contribution))
                else
                    local ok, err = pcall(attribute_power, b, dealt, profile, target, weakspot, attack_type)
                    if not ok and not rec.power_error_logged then
                        rec.power_error_logged = true
                        mod.dlog("working out a blessing's power failed: %s", tostring(err))
                    end
                end
            end
        end
        -- Explosions and other hits that aren't a swing or a shot (a grenade launcher's grenades) take the
        -- player's stats too; the game's calculation says whether the blessing added to them
        if calc and kind == "other" and b.tracked and b.active and b.contribution and dealt > 0
            and credit_hit(b, calc, dealt, killed, power_strength(b.contribution)) and killed then
            b.on.kills = b.on.kills + 1
        end
        -- A debuff it put on an enemy helps every hit on that enemy, whichever weapon dealt it
        if calc and dealt > 0 and not b.tracked and next(b.target_buffs) and credit_hit(b, calc, dealt, killed, 0) then
            b.on.hits, b.on.damage = b.on.hits + 1, b.on.damage + dealt
            if killed then b.on.kills = b.on.kills + 1 end
        end
    end
end

function mod.rec_poll_blessings(fixed_time) poll_blessings(fixed_time) end

local function blessing_summary(duration)
    poll_blessings()
    local out = {}
    for n, b in ipairs(rec.blessings) do
        local uptime = b.uptime + (b.active and (duration - (b.since or 0)) or 0)
        -- Keyed by id because the file format has no arrays; n keeps the weapon's order.
        out[b.slot .. ":" .. b.id] = {
            n = n, id = b.id, name = b.name, slot = b.slot, tracked = b.tracked, activations = b.activations,
            max_stacks = b.max_stacks, uptime = uptime, on = b.on, off = b.off, procs = b.procs, shots_avoided = b.shots_avoided, toughness = b.toughness, ammo_gained = b.ammo_gained,
            power_hits = b.power_hits, power_strength = b.power_strength, power_max = b.power_max, extra_damage = b.extra_damage, power_damage = b.power_damage,
            saves_ammo = b.saves_ammo, passive = b.passive, effect = b.effect, kills_decided = b.kills_decided, vented = b.vented, vent_kind = b.vent_kind, crit_rolls = b.crit_rolls, crit_caused = b.crit_caused, shots = b.shots, discounted = b.discounted, full_cost = b.full_cost, ammo_saved = b.ammo_saved,
        }
    end
    return out
end

local function on_buff(op, player, buff_instance)
    if not rec.active or player ~= local_player() then return end
    local name = buff_instance:template_name()
    if not name then return end
    if buff_ignored(name) then return end
    rec.s.buff_events = rec.s.buff_events + 1
    emit("buff", { name = name, op = op, stacks = op ~= "remove" and buff_instance:stack_count() or nil })
end

local listener = rec.listener
function listener.on_buff_added(_, player, buff_instance) on_buff("add", player, buff_instance) end
function listener.on_buff_stack_added(_, player, buff_instance) on_buff("stack", player, buff_instance) end
function listener.on_buff_removed(_, player, buff_instance) on_buff("remove", player, buff_instance) end

local EVENTS = {
    event_player_buff_added = "on_buff_added",
    event_player_buff_stack_added = "on_buff_stack_added",
    event_player_buff_removed = "on_buff_removed",
}

-- --------------------------------------------------------------------- control

-- A failure costs the Special row, whose hits then count as light or heavy, and not the recording.
local function loadout_special_profiles(player)
    local ok, special = pcall(function()
        local WeaponTemplate = mod:original_require("scripts/utilities/weapon/weapon_template")
        local loadout = player:profile().loadout
        local templates = {}
        for _, slot in ipairs(AMMO_SLOTS) do
            local template = WeaponTemplate.weapon_template_from_item(loadout[slot])
            if template then templates[#templates + 1] = template end
        end
        return mod.rec_special_profiles(templates)
    end)
    if ok then return special end
    mod.dlog("reading weapon specials failed: %s", tostring(special))
    return {}
end

-- options (drills): targets = set of units to count, meta = fields for the start event.
function mod.rec_start(options)
    if rec.active then
        mod:echo("%s", mod:localize("echo_rec_already", tostring(rec.path)))
        return false
    end
    local player = local_player()
    if not player or not player.player_unit then
        mod:echo("%s", mod:localize("echo_rec_no_player"))
        return false
    end
    reset_counters()
    local snap = build_snapshot(player)
    rec.file_name = "la_rec_" .. rec_os.date("%Y%m%d_%H%M%S") .. "_" .. tostring(snap.class or "unknown") .. ".jsonl"
    rec.path = LOG_DIR .. rec.file_name
    local file, err = rec_io.open(rec.path, "w")
    if not file then
        mod:echo("%s", mod:localize("echo_rec_cant_open", rec.path, tostring(err)))
        return false
    end
    for i = 1, #AMMO_SLOTS do
        local ok, total = pcall(slot_ammo_total, player.player_unit, AMMO_SLOTS[i])
        rec.last_total[AMMO_SLOTS[i]] = ok and total or nil
    end
    rec.targets = options and options.targets or nil
    rec.credited, rec.target_breed = {}, {}
    if rec.targets then
        local Breed = mod:original_require("scripts/utilities/breed")
        for unit in pairs(rec.targets) do
            local breed = Breed.unit_breed_or_nil(unit)
            rec.target_breed[unit] = breed and breed.name or "unknown"
        end
    end
    rec.special_profiles = loadout_special_profiles(player)
    rec.blessings = read_blessings(player)
    rec.blessing_instances, rec.power_stats, rec.power_error_logged = nil, nil, nil
    rec.blessing_buffs = {}
    rec.target_names, rec.target_shares = nil, nil
    for _, b in ipairs(rec.blessings) do
        for name in pairs(b.own) do rec.blessing_buffs[name] = b.slot end
        for name in pairs(b.effects) do rec.blessing_buffs[name] = b.slot end
    end
    rec.start_toughness_damage = player_toughness_damage()
    rec.last_toughness_damage = rec.start_toughness_damage
    local session = Managers.state.game_session
    rec.is_host = session and session:is_server() or false
    rec.file, rec.t0, rec.active = file, now(), true
    for event, method in pairs(EVENTS) do
        Managers.event:register(listener, event, method)
    end
    snap.date = rec_os.date("%Y-%m-%d %H:%M:%S")
    snap.hosted = rec.is_host
    for k, v in pairs(options and options.meta or {}) do snap[k] = v end
    rec.start_fields = snap
    rec.build_state = nil
    emit("start", snap)
    mod.history_note_file(rec.file_name)
    mod.dlog("recording started: %s, class %s, preset %s", rec.path, tostring(snap.class), tostring(snap.preset_slot))
    if not options then mod:echo("%s", mod:localize("echo_rec_started", rec.path)) end
    return true
end

-- A drill applies Build State after the recording starts, so it's too late for the start event.
function mod.rec_note_build_state(text)
    rec.build_state = text
    emit("build_state", { text = text })
end

-- Last resort for when rec_stop itself failed: a stuck recording would block every drill.
function mod.rec_force_stop()
    for event in pairs(EVENTS) do
        pcall(Managers.event.unregister, Managers.event, listener, event)
    end
    if rec.file then pcall(rec.file.close, rec.file) end
    rec.file, rec.active, rec.targets = nil, false, nil
end

-- Returns the finished run, { start, summary, finished }, the same lines the file holds, or nil if
-- nothing was recording. end_fields are added to the summary.
function mod.rec_stop(reason, quiet, end_fields)
    if not rec.active then
        if reason ~= "exit" and not quiet then mod:echo("%s", mod:localize("echo_rec_not_recording")) end
        return nil
    end
    for event in pairs(EVENTS) do
        pcall(Managers.event.unregister, Managers.event, listener, event)
    end
    local s = rec.s
    local duration = now() - rec.t0
    -- Everything lost that isn't still missing came back, whichever way it did.
    local end_toughness_damage = LEFT_THE_GAME[reason] and rec.last_toughness_damage or player_toughness_damage()
    s.toughness_regained = (end_toughness_damage and rec.start_toughness_damage)
        and math.max(0, s.toughness_lost - (end_toughness_damage - rec.start_toughness_damage)) or 0
    local summary = {
        reason = reason or "stop",
        hosted = rec.is_host,
        duration = duration,
        rolls = s.rolls, crits = s.crits, expected_crits = s.expected,
        ranged_rolls = s.ranged_rolls, ranged_crits = s.ranged_crits, ranged_expected = s.ranged_expected,
        melee_rolls = s.melee_rolls, melee_crits = s.melee_crits, melee_expected = s.melee_expected,
        shots = s.shots, ammo_spent = rec.ammo_spent,
        hits = s.hits, damage = s.damage, raw_damage = s.raw_damage, kills = s.kills,
        first_hit_t = rec.first_hit_t, last_hit_t = rec.last_hit_t,
        buff_events = s.buff_events,
        hits_taken = s.hits_taken, health_lost = s.health_lost,
        toughness_lost = s.toughness_lost, toughness_breaks = s.toughness_breaks,
        toughness_regained = s.toughness_regained,
        dodges = s.dodges, dodges_useful = s.dodges_useful,
        successful_dodges = s.successful_dodges, successful_dodges_other = s.successful_dodges_other,
        shots_dodged = s.shots_dodged, shots_dodged_other = s.shots_dodged_other,
        blocks = s.blocks, blocks_useful = s.blocks_useful, attacks_blocked = s.attacks_blocked,
        perfect_blocks = s.perfect_blocks, blocks_broken = s.blocks_broken,
        by_attack = s.by_attack, by_breed = s.by_breed, by_swing = s.by_swing, by_other = s.by_other,
        state = rec.build_state,
        blessings = rec.blessings and #rec.blessings > 0 and blessing_summary(duration) or nil,
    }
    for name, value in pairs(end_fields or {}) do summary[name] = value end
    -- A client never sees damage before toughness, so these would read as zero.
    if rec.is_host then
        summary.incoming, summary.toughness_incoming, summary.toughness_taken = s.incoming, s.toughness_incoming, s.toughness_taken
        summary.corruption_taken, summary.biggest_hit = s.corruption_taken, s.biggest_hit
    else
        summary.kills_unresolved = s.kills_unresolved
    end
    for _, kind in ipairs({ "ranged", "melee", "other" }) do
        for name, value in pairs(s[kind]) do summary[kind .. "_" .. name] = value end
    end
    mod.report_compare(rec.start_fields, summary)
    emit("summary", summary)
    pcall(rec.file.close, rec.file)
    rec.file, rec.active, rec.targets = nil, false, nil
    mod.dlog("recording stopped (%s) after %.1fs: %d shots, %d rolls, %d hits, %.0f damage, %d kills, %d ammo",
        tostring(reason), duration, s.shots, s.rolls, s.hits, s.damage, s.kills, rec.ammo_spent)
    if not quiet then
        mod:echo("%s", mod:localize("echo_rec_stopped", s.crits, s.rolls, s.expected, s.kills, s.shots, tostring(rec.path)))
    end
    return { start = rec.start_fields, summary = summary, finished = true }
end
