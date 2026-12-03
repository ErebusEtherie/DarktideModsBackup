#!/usr/bin/env python3
"""Print the in-game report from a recording, using only Python.

Every drill, and every Start Recording, writes a la_rec_*.jsonl file to this folder. In the game,
Load History in the F8 window opens the same runs.

examples:
  python la_stats.py                   the newest recording
  python la_stats.py --list            every recording, numbered, newest first
  python la_stats.py 3                 number 3 from that list (a file name works too)
  python la_stats.py --compare         the newest against the last run with the same setup
  python la_stats.py 1 --compare 4     number 1 against number 4
  python la_stats.py --json            the same numbers as JSON, for your own scripts

What each number means is in TOOLS.md.
"""
import argparse
import json
import sys
from collections import Counter
from pathlib import Path

MOD = Path(__file__).resolve().parent
sys.path.insert(0, str(MOD))  # python -I leaves the script's folder off the path
import la_build as build

HIT_KINDS = ("ranged", "melee", "other")
# The recorder's groups for the Other Offense tab, first match wins. Keep with OTHER_SOURCES there.
OTHER_SOURCES = (("Brain Rupture", ("psyker_smite_kill",)), ("Bleed", ("bleed",)), ("Sonic Claw", ("chordclaw",)), ("Soulblaze", ("warpfire",)), ("Burn", ("burning",)), ("Toxin", ("toxin", "toxic")),
                 ("Shock", ("stun_interval", "shock", "chain_light")), ("Grenades", ("grenade", "krak")))
SWING_NAMES = (("light", "Light"), ("heavy", "Heavy"), ("special", "Special"), ("other", "Other"))
ARMOR_NAMES = {"armored": "Flak", "berserker": "Maniac", "disgustingly_resilient": "Infested", "resistant": "Unyielding",
               "super_armor": "Carapace", "unarmored": "Unarmored", "void_shield": "Void Shield", "unknown": "Unknown"}
END_REASONS = {"all_dead": "All enemies dead", "time_limit": "Time limit reached", "stopped": "Stopped by player",
               "downed": "You went down", "died": "You died", "stop": "Recording stopped", "left_mission": "Left the mission",
               "left_psykhanium": "Left the Psykhanium", "exit": "Left the game", "error": "Stopped by an error"}
PERK_GROUPS = {"primary": "melee_common", "secondary": "ranged_common"}
GEAR = (("primary", "Melee"), ("secondary", "Ranged"), ("attachment_1", "Curio 1"),
        ("attachment_2", "Curio 2"), ("attachment_3", "Curio 3"))


# ------------------------------------------------------------------------ reading

def load(path):
    """A recording's events. Older recordings wrote a hit's ranged/melee/other over its event
    type, so those lines are put back the way newer ones are."""
    events = []
    for line in Path(path).read_text(encoding="utf-8", errors="replace").splitlines():
        if not line.strip():
            continue
        try:
            event = json.loads(line)
        except ValueError:
            continue  # a crash can cut the last line short
        if event.get("kind") in HIT_KINDS:
            event["hit_kind"], event["kind"] = event["kind"], "hit"
        events.append(event)
    return events


def recordings():
    """Every recording, newest first. Their names start with the time they were made."""
    return sorted(MOD.glob("la_rec_*.jsonl"), key=lambda p: p.name, reverse=True)


def of_kind(events, kind):
    return [e for e in events if e.get("kind") == kind]


def rebuild_summary(events):
    """Totals from the events, for a recording that never finished, such as after a crash.
    Ammo, toughness and whether a dodge or block helped are only worked out when it stops."""
    s = Counter()
    first = {}
    last = {}
    by_swing = {}
    for hit in of_kind(events, "hit"):
        if hit.get("not_enemy"):
            continue
        kind = hit.get("hit_kind", "other")
        dealt, raw = hit.get("dmg", 0), hit.get("raw", 0)
        if hit.get("swing"):
            swing = by_swing.setdefault(hit["swing"], Counter())
            swing["hits"] += 1
            swing["damage"] += dealt
            swing["kills"] += 1 if hit.get("kill") else 0
            if hit.get("can_crit") and dealt > 0:
                swing["crit_capable"] += 1
                swing["crit_hits"] += 1 if hit.get("crit") else 0
                swing["weakspot_hits"] += 1 if hit.get("ws") else 0
        for prefix in ("", kind + "_"):
            s[prefix + "hits"] += 1
            s[prefix + "damage"] += dealt
            s[prefix + "raw_damage"] += raw
            s[prefix + "kills"] += 1 if hit.get("kill") else 0
        if hit.get("can_crit") and dealt > 0:
            s[kind + "_crit_capable"] += 1
            s[kind + "_crit_hits"] += 1 if hit.get("crit") else 0
            s[kind + "_weakspot_hits"] += 1 if hit.get("ws") else 0
        first.setdefault("first_hit_t", hit["t"])
        first.setdefault(kind + "_first_t", hit["t"])
        last["last_hit_t"] = hit["t"]
        last[kind + "_last_t"] = hit["t"]
    for roll in of_kind(events, "crit_roll"):
        prefix = "melee_" if roll.get("atk") == "melee" else "ranged_"
        s[prefix + "rolls"] += 1
        s[prefix + "crits"] += 1 if roll.get("crit") else 0
        s[prefix + "expected"] += roll.get("chance", 0)
    s["shots"] = len(of_kind(events, "shot"))
    s["dodges"] = len(of_kind(events, "dodge"))
    s["blocks"] = len(of_kind(events, "block_up"))
    s["successful_dodges"] = len(of_kind(events, "dodged"))
    s["shots_dodged"] = len(of_kind(events, "shot_dodged"))
    s["attacks_blocked"] = len(of_kind(events, "blocked"))
    s["blocks_broken"] = len([b for b in of_kind(events, "blocked") if b.get("broken")])
    s["perfect_blocks"] = len([b for b in of_kind(events, "blocked") if b.get("perfect")])
    s["health_lost"] = sum(h.get("health", h.get("dmg", 0)) for h in of_kind(events, "hit_taken"))
    s["hits_taken"] = len([h for h in of_kind(events, "hit_taken") if h.get("through") or h.get("res") not in NOT_A_HIT])
    s["duration"] = events[-1].get("t", 0) if events else 0
    return {**s, **first, **last, "by_swing": by_swing}


# The recorder's list of attack results that didn't land. The game's names for them.
NOT_A_HIT = ("blocked", "dodged", "friendly_fire")


def other_source(hit):
    """What a hit that isn't a weapon's own came from, by its damage profile."""
    profile = hit.get("prof")
    if not profile:
        return build.pretty(hit.get("atk") or "other")
    for name, patterns in OTHER_SOURCES:
        if any(pattern in profile for pattern in patterns):
            return name
    return build.pretty(profile)


def burn_name(key, summary):
    """The Other Offense row for a share of burn damage: Soulblaze for the talents, or the weapon
    whose own stacks lit the enemy."""
    if not key.startswith("burn_"):
        return "Soulblaze"
    weapon = ((summary.get("by_other") or {}).get(key) or {}).get("weapon") or build.pretty(key[len("burn_"):])
    return f"{weapon} - Burn"


def analyze(path):
    """Everything the report shows, as plain data. --json prints this."""
    events = load(path)
    start = next(iter(of_kind(events, "start")), {})
    for note in of_kind(events, "build_state"):
        start = {**start, "state": note.get("text", "")}
    summary = next(iter(of_kind(events, "summary")), None)
    s = summary or rebuild_summary(events)
    # The start says what Havoc's modifiers reached at first, the summary how many by the end.
    if s.get("havoc") is not None:
        start = {**start, "havoc": s["havoc"]}

    by_attack, by_enemy, by_other = {}, {}, {}
    for hit in of_kind(events, "hit"):
        if hit.get("not_enemy"):
            continue
        if hit.get("hit_kind", "other") == "other" and (hit.get("dmg", 0) > 0 or hit.get("kill")):
            shares = hit.get("burn")
            if shares:
                # A burn tick shared between the sources that lit the enemy, as the recorder split it.
                main = max(shares, key=lambda k: (shares[k], k))
                for key, share in shares.items():
                    source = by_other.setdefault(burn_name(key, s), {"hits": 0, "damage": 0, "kills": 0})
                    source["hits"] += share
                    source["damage"] += hit.get("dmg", 0) * share
                    source["kills"] += 1 if hit.get("kill") and key == main else 0
            else:
                source = by_other.setdefault(other_source(hit), {"hits": 0, "damage": 0, "kills": 0})
                source["hits"] += 1
                source["damage"] += hit.get("dmg", 0)
                source["kills"] += 1 if hit.get("kill") else 0
        attack = by_attack.setdefault(hit.get("atk") or "other", {"hits": 0, "damage": 0})
        attack["hits"] += 1
        attack["damage"] += hit.get("dmg", 0)
        enemy = by_enemy.setdefault(hit.get("breed", "unknown"), {"hits": 0, "damage": 0, "kills": 0})
        enemy["hits"] += 1
        enemy["damage"] += hit.get("dmg", 0)
        enemy["kills"] += 1 if hit.get("kill") else 0
        if hit.get("armor"):
            armor = enemy.setdefault("armor", {})
            armor[hit["armor"]] = armor.get(hit["armor"], 0) + 1

    duration = s.get("duration", 0)
    active = s.get("last_hit_t", 0) - s.get("first_hit_t", 0)
    damage = s.get("damage", 0)
    return {
        "file": Path(path).name, "finished": summary is not None, "start": start, "summary": s,
        "dps": damage / duration if duration > 0 else 0,
        "dps_while_hitting": damage / active if active > 0 else 0,
        "by_attack": by_attack, "by_enemy": by_enemy, "by_other": by_other,
    }


def setup_key(run):
    """Runs compare when these match, as they do in the game."""
    start = run["start"]
    return tuple(start.get(k) for k in ("drill", "wave", "boost", "difficulty", "drill_challenge", "time_limit",
                                        "hostile", "state", "havoc", "coherency"))


# ------------------------------------------------------------------------ names

def breed_name(breed):
    entry = build.NAMES.get("breeds", {}).get(breed) or {}
    return entry.get("name") or build.pretty(breed)


def armor_row(by_armor):
    """"Carapace 12, Flak 30", most hit first."""
    ordered = sorted(by_armor.items(), key=lambda kv: (-kv[1], kv[0]))
    return ", ".join(f"{ARMOR_NAMES.get(armor, armor)} {count}" for armor, count in ordered)


def talent_name(archetype, talent):
    entry = build.NAMES.get("talents", {}).get(archetype, {}).get(talent) or {}
    return entry.get("name") or build.pretty(talent)


def gear_names():
    """Item id to display name, from every item in loadouts.json."""
    names = {}
    for character in build.load_json(build.LOADOUTS_PATH).get("characters", []):
        builds = [character.get("equipped", {}).get("slots", {})] + [p.get("loadout", {}) for p in character.get("presets", [])]
        for slots in builds:
            for item in slots.values():
                name = (item.get("display_name_localized") or "").strip()
                if name:
                    names[item.get("weapon_template") or str(item.get("name", "")).rsplit("/", 1)[-1]] = name
    return names


def trait_name(trait, template, key):
    """A recording has only the id's last part. Each weapon family has its own blessings, and
    the same perk id exists for melee, ranged and curios, so the slot decides which it is."""
    family = str(template).rsplit("_m", 1)[0]
    group = PERK_GROUPS.get(key, "gadget_common")
    suffix = "/" + trait
    matches = [item_id for item_id in build.ITEM_NAMES if item_id.endswith(suffix)]
    matches.sort(key=lambda item_id: f"/bespoke_{family}/" not in item_id and f"/{group}/" not in item_id)
    name = build.disp(matches[0]) if matches else None
    return name or build.pretty(trait)


def trait_list(text, template, key):
    out = []
    for part in filter(None, str(text or "").split(",")):
        trait, _, rarity = part.partition("@")
        out.append(f"{trait_name(trait, template, key)} {build.tier(int(rarity) if rarity.isdigit() else None)}".strip())
    return out


# ------------------------------------------------------------------------ report

def pct(part, whole):
    return f"{100 * part / whole:.0f}%" if whole > 0 else "-"


def percent_change(value, previous):
    return f"{100 * (value - previous) / previous:+.0f}%" if previous > 0 else "-"


def kills_text(run):
    target = run["start"].get("target_count")
    kills = run["summary"].get("kills", 0)
    return f"{kills} / {target}" if target else str(kills)


def section(title, lines):
    return ["", f"== {title} =="] + lines


def setup_names(start):
    """(wave, boost, difficulty). Recordings from before display names were saved have ids instead."""
    wave = start.get("drill_name") or build.pretty(start.get("drill", "")).capitalize()
    boost = start.get("boost_name") or build.pretty(start.get("boost", "")).capitalize()
    difficulty = start.get("difficulty_name")
    if not difficulty:
        challenge = start.get("drill_challenge")
        difficulty = f"Challenge {challenge}" if challenge is not None else "Unknown"
    return wave, boost, difficulty


def offense_lines(run, kind, extra):
    s = run["summary"]

    def get(name):
        return s.get(f"{kind}_{name}", 0)

    damage = get("damage")
    duration = s.get("duration", 0)
    first = s.get(f"{kind}_first_t")
    active = (get("last_t") - first) if first is not None else 0
    capable = get("crit_capable")
    lines = [
        f"Damage: {damage:.0f} ({pct(damage, s.get('damage', 0))} of total)",
        f"DPS: {damage / duration if duration > 0 else 0:.0f}",
        f"DPS while hitting: {damage / active if active > 0 else 0:.0f}",
        f"Overkill: {get('raw_damage') - damage:.0f} (not in Damage)",
        f"Kills: {get('kills')}",
    ]
    if first is not None:
        lines.append(f"First hit at {first:.1f}s")
    lines += extra
    lines += [
        f"Hits: {get('hits')}",
        f"Crits: {get('crit_hits')} of {capable} hits ({pct(get('crit_hits'), capable)})",
        f"Weakspots: {get('weakspot_hits')} of {capable} hits ({pct(get('weakspot_hits'), capable)})",
        f"Crit rolls: {get('crits')} of {get('rolls')} (expected {get('expected'):.1f})",
    ]
    return lines


def defense_lines(run):
    s = run["summary"]

    def get(name):
        return s.get(name, 0)

    lines = [f"Hits taken: {get('hits_taken')}"]
    if "incoming" in s:
        lines.append(f"Incoming damage: {s['incoming']:.0f}")
    lines.append(f"Health lost: {get('health_lost'):.0f}")
    if "corruption_taken" in s:
        lines.append(f"Corruption taken: {s['corruption_taken']:.0f}")
        lines.append(f"Biggest hit: {get('biggest_hit'):.0f}")
    lines.append("Normal healing can't restore corruption.")
    lines.append("At 0 health you go down. With 1 wound or less after corruption, you die.")
    if "toughness_lost" in s:
        lines.append(f"Toughness lost: {s['toughness_lost']:.0f} ({get('toughness_breaks')} breaks)")
        lines.append(f"Toughness regained: {get('toughness_regained'):.0f}")
    if "toughness_incoming" in s:
        reduced = s["toughness_incoming"] - get("toughness_taken")
        lines.append(f"Toughness damage reduced: {reduced:.0f} ({pct(reduced, s['toughness_incoming'])})")
    lines.append("")
    if "dodges_useful" in s:
        lines.append(f"Dodges: {get('dodges')} ({s['dodges_useful']} useful, {get('dodges') - s['dodges_useful']} wasted)")
    else:
        lines.append(f"Dodges: {get('dodges')}")
    lines.append(f"Successful dodges: {get('successful_dodges')} ({get('successful_dodges_other')} by slide or buff)")
    lines.append(f"Shots dodged: {get('shots_dodged')} ({get('shots_dodged_other')} by sprint or slide)")
    if "blocks_useful" in s:
        lines.append(f"Blocks: {get('blocks')} ({s['blocks_useful']} useful, {get('blocks') - s['blocks_useful']} wasted)")
    else:
        lines.append(f"Blocks: {get('blocks')}")
    lines.append(f"Attacks blocked: {get('attacks_blocked')} ({get('perfect_blocks')} perfect, {get('blocks_broken')} broken)")
    lines += ["",
              "Successful dodges are what stack Reciprocity. Shots dodged don't stack it.",
              "Useful: the dodge avoided either kind.",
              "Perfect: within 0.3s of raising block, plus any talent bonus.",
              "Broken: the block ran out of stamina."]
    return lines


def setup_build_lines(start):
    lines = []
    gear = gear_names()
    for key, title in GEAR:
        template = start.get(key)
        if not template:
            continue
        traits = trait_list(start.get(f"{key}_blessings"), template, key) + trait_list(start.get(f"{key}_perks"), template, key)
        # The names the game showed when the run was recorded, when it saved them.
        saved = [t for t in (start.get(f"{key}_blessings_text", "") + "|" + start.get(f"{key}_perks_text", "")).split("|") if t]
        main = start.get(f"{key}_main")
        lines.append(f"{title}: {start.get(f'{key}_title') or gear.get(template, build.pretty(template))}"
                     + (f" ({', '.join(saved or traits)})" if (saved or traits) else "")
                     + (f" - {main}" if main else ""))
    talents = [talent_name(start.get("class"), t) for t in filter(None, str(start.get("talents") or "").split(","))]
    if talents:
        counts = Counter(talents)
        lines.append("Talents: " + ", ".join(n if c == 1 else f"{n} x{c}" for n, c in sorted(counts.items())))
    return lines


def effect_lines(lines, b):
    """What a blessing added, from the game's damage calculation and crit roll run again without it.
    Returns whether there was anything to show."""
    shown = False
    hits = b.get("power_hits", 0)
    if hits > 0:
        if b.get("power_max", 0) > 0:
            lines.append(f"  Strength +{100 * b['power_strength'] / hits:.0f}% avg, up to +{100 * b['power_max']:.0f}%")
        lines.append(f"  +{b['extra_damage']:.0f} damage on {hits} hits ({b['extra_damage'] / hits:.0f} each, "
                     f"+{pct(b['extra_damage'], b['power_damage'] - b['extra_damage'])})")
        kills = (b.get("on") or {}).get("kills", 0)
        if kills > 0:
            lines.append(f"  Needed for {b.get('kills_decided', 0)} of {kills} kills")
        shown = True
    if b.get("crit_rolls", 0) > 0:
        lines.append(f"  Caused {max(0, b.get('crit_caused', 0))} extra crits in {b['crit_rolls']} rolls")
        shown = True
    return shown


CATEGORY_NAMES = {"reload": "faster reloads", "handling": "weapon handling", "movement": "movement", "stagger": "stagger", "cleave": "cleave",
                  "suppression": "suppression", "defence": "defence", "heat": "heat and peril", "reach": "reach and area", "other": "utility effect"}


def verdict_lines(lines, b):
    """Said when a blessing had nothing to show, so the row still says whether it was worth having.
    Keep this matching verdict_lines in the report file. Older runs have no effect."""
    effect = b.get("effect")
    if effect == "damage":
        lines.append("  Added no damage")
    elif effect == "crit":
        lines.append(f"  Caused {max(0, b.get('crit_caused', 0))} extra crits in {b.get('crit_rolls', 0)} rolls")
    elif effect:
        lines.append(f"  Adds no damage: {CATEGORY_NAMES.get(effect, CATEGORY_NAMES['other'])}")


def blessing_lines(s, slot):
    """One weapon's blessings: how often each was on, and what its hits did with and without it.
    Keep this matching blessing_lines in the report file. Older runs have none."""
    found = sorted((b for b in (s.get("blessings") or {}).values() if b.get("slot") == slot), key=lambda b: b.get("n", 0))
    if not found:
        return []

    def side(label, data):
        hits = data.get("hits", 0)
        avg = data.get("damage", 0) / hits if hits else 0
        return f"  {label}: {hits} hits, {avg:.0f} avg, {pct(data.get('crit_hits', 0), data.get('crit_capable', 0))} crits"

    duration = s.get("duration", 0)
    lines = ["", "Blessings"]
    for b in found:
        lines.append(str(b.get("name")))
        procs = b.get("procs", 0)
        if b.get("saves_ammo") and b.get("shots", 0) > 0:
            lines.append(f"  Cheap shots: {b['discounted']} of {b['shots']}")
            lines.append(f"  Saved {b['ammo_saved']} ammo ({pct(b['ammo_saved'], b['full_cost'])} of full cost)")
        elif b.get("passive"):
            if not effect_lines(lines, b):
                verdict_lines(lines, b)
            if procs > 0:
                lines.append(f"  Triggered {procs} times")
        elif b.get("tracked") is not False and (b.get("activations", 0) > 0 or b.get("uptime", 0) > 0):
            lines.append(f"  Active {b['activations']} times, {b['uptime']:.0f}s ({pct(b['uptime'], duration)}), max {b['max_stacks']} stacks")
            if effect_lines(lines, b):
                if not b.get("effect"):
                    if b["off"]["hits"] > 0:
                        lines.append(side("Without it", b["off"]))
                elif b["on"]["hits"] + b["off"]["hits"] > 0:
                    lines.append(f"  On for {b['on']['hits']} of {b['on']['hits'] + b['off']['hits']} hits")
            elif b.get("effect"):
                verdict_lines(lines, b)
            else:
                lines.append(side("Active", b["on"]))
                lines.append(side("Without it", b["off"]))
        elif procs > 0 or b.get("power_hits", 0) > 0:
            extra = (f", {100 * b['vented']:.0f}% {'peril' if b.get('vent_kind') == 'peril' else 'heat'} removed" if b.get("vented", 0) > 0
                     else f", {b['ammo_gained']} ammo into the clip" if b.get("ammo_gained", 0) > 0
                     else f", {b['toughness']:.0f} toughness" if b.get("toughness", 0) > 0
                     else f", {b['shots_avoided']} ranged shots avoided" if b.get("shots_avoided", 0) > 0 else "")
            added = effect_lines(rows := [], b)
            if extra or added or b.get("effect") in (None, "damage"):
                lines.append(f"  Triggered {procs} times" + extra)
            else:
                lines.append(f"  Triggered {procs} times, nothing measurable gained")
            lines += rows
            if not added and b.get("effect") == "damage":
                verdict_lines(lines, b)
        else:
            lines.append("  Never triggered")
    return lines


def report_lines(run):
    start, s = run["start"], run["summary"]

    def get(name):
        return s.get(name, 0)

    is_drill = bool(start.get("drill"))
    wave, boost, difficulty = setup_names(start)
    hostile = start.get("hostile")
    hostility = "Hostile" if hostile else "Passive"

    lines = [run["file"]]
    who = f"{start.get('character', 'Unknown')} ({build.class_name(start.get('class'))})"
    lines.append(f"{who}, preset {start.get('preset_slot', '?')}, {start.get('date', 'unknown date')}")
    if is_drill:
        lines.append(f"{wave}  |  {boost}  |  {difficulty}  |  {hostility}")
    else:
        lines.append(f"Recording in {build.pretty(start.get('mission', 'unknown mission'))}")
    if run["finished"]:
        reason = s.get("reason")
        lines.append(f"{END_REASONS.get(reason, reason)} after {get('duration'):.1f}s" + (f"  |  {start['label']}" if start.get("label") else ""))
    else:
        lines.append(f"This recording never finished, so its totals are rebuilt from {get('duration'):.1f}s of events. "
                     "Ammo and toughness aren't available.")
    if start.get("hosted") is False:
        lines.append("Live mission: damage is an estimate, and per-shot figures are looser than totals. See TOOLS.md.")

    ammo = get("ammo_spent")
    ammo_line = f"Ammo spent: {ammo} ({get('ranged_damage') / ammo:.1f} damage each)" if ammo > 0 else None
    summary = [f"DPS: {run['dps']:.0f}", f"Time: {get('duration'):.1f}s", f"Kills: {kills_text(run)}",
               f"Damage: {get('damage'):.0f}", f"DPS while hitting: {run['dps_while_hitting']:.0f}"]
    for kind, name in (("ranged", "Ranged"), ("melee", "Melee")):
        capable = get(f"{kind}_crit_capable")
        summary.append(f"{name}: {get(f'{kind}_damage'):.0f} damage, {pct(get(f'{kind}_crit_hits'), capable)} crits, "
                       f"{pct(get(f'{kind}_weakspot_hits'), capable)} weakspots")
    if get("other_hits") > 0:
        summary.append(f"Other (DoT, grenades, abilities): {get('other_damage'):.0f} damage")
    if ammo_line:
        summary.append(ammo_line)
    if s.get("kills_unresolved"):
        summary.append(f"Kills that couldn't be matched to an enemy: {s['kills_unresolved']}")
    lines += section("Summary", summary)

    ranged_extra = [f"Shots: {get('shots')}"] + ([ammo_line] if ammo_line else [])
    lines += section("Ranged", offense_lines(run, "ranged", ranged_extra) + blessing_lines(s, "secondary"))
    melee = offense_lines(run, "melee", [f"Swings: {get('melee_rolls')}"])
    swings = []
    for key, name in SWING_NAMES:
        v = s.get("by_swing", {}).get(key)
        if v:
            capable = v.get("crit_capable", 0)
            swings.append(f"{name}: {v.get('damage', 0):.0f} damage, {v.get('hits', 0)} hits ({pct(v.get('damage', 0), get('melee_damage'))})")
            swings.append(f"    {pct(v.get('crit_hits', 0), capable)} crits, {pct(v.get('weakspot_hits', 0), capable)} weakspots")
    if swings:
        melee += ["", "By swing"] + swings + ["", "Special: special attacks and activated swings"]
    lines += section("Melee", melee + blessing_lines(s, "primary"))

    by_other = sorted(run["by_other"].items(), key=lambda kv: (-kv[1]["damage"], kv[0]))
    other = offense_lines(run, "other", [])[:-4]
    if by_other:
        other += ["", "By source"] + [f"{k}: {v['damage']:.0f} damage, {round(v['hits'])} hits ({pct(v['damage'], get('other_damage'))})"
                                      for k, v in by_other]
    lines += section("Other Offense", other)

    attacks = []
    for name, damage, hits in (("Ranged", get("ranged_damage"), get("ranged_hits")),
                               ("Melee", get("melee_damage"), get("melee_hits")),
                               ("Other Offense", get("other_damage"), sum(round(v["hits"]) for _, v in by_other))):
        if hits > 0:
            attacks.append(f"{name}: {damage:.0f} damage, {hits} hits ({pct(damage, get('damage'))})")
    enemies = []
    for k, v in sorted(run["by_enemy"].items(), key=lambda kv: -kv[1]["damage"]):
        enemies.append(f"{breed_name(k)}: {v['damage']:.0f} damage, {v['kills']} kills")
        if v.get("armor"):
            enemies.append("    " + armor_row(v["armor"]))
    lines += section("Breakdown", ["By attack"] + (attacks or ["None"]) + ["", "By enemy"] + (enemies or ["None"]))

    # Passive enemies never attack, so every dodge and block would look wasted.
    if hostile or not is_drill:
        lines += section("Defense", defense_lines(run))

    setup = []
    if is_drill:
        setup += [f"Wave: {wave}", f"Boost: {boost}", f"Difficulty: {difficulty}",
                  f"Enemies: {hostility}", f"Time limit: {start.get('time_limit')}s"]
        for title, key in (("Custom Wave", "spawns"), ("Coherency", "coherency"), ("Build State", "state"), ("Havoc", "havoc")):
            if start.get(key):
                setup.append(f"{title}: {start[key]}")
    setup += setup_build_lines(start)
    lines += section("Setup", setup)
    return lines


def build_changes(old, new):
    """What differs between two runs' builds: the usual reason to compare them."""
    changes = []
    for key, title in GEAR:
        for part in ("", "_blessings", "_perks"):
            if old["start"].get(key + part) != new["start"].get(key + part):
                changes.append(f"{title}{part.replace('_', ' ')}: changed")
    archetype = new["start"].get("class")
    old_talents = set(filter(None, str(old["start"].get("talents") or "").split(",")))
    new_talents = set(filter(None, str(new["start"].get("talents") or "").split(",")))
    changes += [f"Talent added: {talent_name(archetype, t)}" for t in sorted(new_talents - old_talents)]
    changes += [f"Talent removed: {talent_name(archetype, t)}" for t in sorted(old_talents - new_talents)]
    return changes


def compare_lines(old, new):
    a, b = old["summary"], new["summary"]
    lines = [f"Before: {old['file']}", f"After:  {new['file']}"]
    if setup_key(old) != setup_key(new):
        lines.append("These runs had different setups, so differences may not come from the build.")
    lines += ["", f"{'':20}{'Before':>12}{'After':>12}{'Change':>10}"]

    def row(name, before, after, shown="{:.0f}", change=None):
        change = percent_change(after, before) if change is None else change
        lines.append(f"{name:20}{shown.format(before):>12}{shown.format(after):>12}{change:>10}")

    def diff_row(name, key):
        before, after = a.get(key, 0), b.get(key, 0)
        row(name, before, after, change=f"{after - before:+.0f}")

    row("DPS", old["dps"], new["dps"])
    row("Damage", a.get("damage", 0), b.get("damage", 0))
    row("Time", a.get("duration", 0), b.get("duration", 0), "{:.1f}s", f"{b.get('duration', 0) - a.get('duration', 0):+.1f}s")
    diff_row("Kills", "kills")
    diff_row("Ammo spent", "ammo_spent")
    if new["start"].get("hostile") or old["start"].get("hostile"):
        diff_row("Hits taken", "hits_taken")
        diff_row("Toughness lost", "toughness_lost")
        diff_row("Health lost", "health_lost")
    lines += ["", "Build changes"] + (build_changes(old, new) or ["None"])
    return lines


def list_lines(files):
    lines = []
    for number, path in enumerate(files, 1):
        run = analyze(path)
        start, s = run["start"], run["summary"]
        what = setup_names(start)[0] if start.get("drill") else build.pretty(start.get("mission", "recording"))
        lines.append(f"{number:3}  {start.get('date', path.name):19}  {build.class_name(start.get('class')):9}  "
                     f"{what[:24]:24}  {s.get('duration', 0):6.1f}s  {run['dps']:7.0f} DPS  {s.get('kills', 0):4} kills"
                     + ("" if run["finished"] else "  (unfinished)"))
    return lines


# ------------------------------------------------------------------------ command line

def find_recording(text, files):
    """A recording from a number in --list, a file name or a path."""
    if text.isdigit():
        number = int(text)
        if not 1 <= number <= len(files):
            sys.exit(f"There's no recording {number}. --list shows {len(files)}.")
        return files[number - 1]
    for path in (Path(text), MOD / text):
        if path.is_file():
            return path
    sys.exit(f"Can't find a recording called {text}.")


def main():
    build.print_safely()
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("recording", nargs="?", help="a number from --list, or a file. Default: the newest")
    parser.add_argument("--list", action="store_true", help="list every recording")
    parser.add_argument("--compare", nargs="?", const="auto", metavar="RECORDING",
                        help="compare with this recording. Default: the last run with the same setup")
    parser.add_argument("--json", action="store_true", help="print the numbers as JSON")
    args = parser.parse_args()

    files = recordings()
    if not files and not args.recording:
        sys.exit(f"No recordings in {MOD}. In the game, press F8 and run a drill or use Start Recording.")
    if args.list:
        print("\n".join(list_lines(files)))
        return
    path = find_recording(args.recording, files) if args.recording else files[0]
    run = analyze(path)

    if args.compare:
        if args.compare == "auto":
            earlier = [analyze(p) for p in files if p.name < Path(path).name]
            old = next((r for r in earlier if setup_key(r) == setup_key(run)), None)
            if not old:
                sys.exit("No earlier run has the same setup. Name one: --compare <number from --list>.")
        else:
            old = analyze(find_recording(args.compare, files))
        if args.json:
            print(json.dumps({"before": old, "after": run}, ensure_ascii=False, indent=1))
        else:
            print("\n".join(compare_lines(old, run)))
        return

    if args.json:
        print(json.dumps(run, ensure_ascii=False, indent=1))
    else:
        print("\n".join(report_lines(run)))


if __name__ == "__main__":
    main()
