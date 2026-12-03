#!/usr/bin/env python3
"""Print a saved build the way the game shows it: talents, weapons, blessings, perks and curios.

Reads loadouts.json from this folder. In the game, press F8 and then Export Loadouts to write it.

examples:
  python la_build.py --list            every character and how many presets it has
  python la_build.py zealot            the active preset
  python la_build.py zealot 3          preset 3, its position in the in-game list
  python la_build.py zealot equipped   what's on the character right now

Class can be psyker, ogryn, veteran, zealot, "hive scum", arbites or skitarii. See TOOLS.md.
"""
import argparse
import json
import re
import sys
from collections import Counter
from pathlib import Path

MOD = Path(__file__).resolve().parent
LOADOUTS_PATH = MOD / "loadouts.json"
NAMES_PATH = MOD / "loc_names.json"

CLASS_NAMES = {"veteran": "Veteran", "zealot": "Zealot", "psyker": "Psyker", "ogryn": "Ogryn",
               "broker": "Hive Scum", "adamant": "Arbites", "cryptic": "Skitarii"}
ALIASES = {"hive scum": "broker", "scum": "broker", "arbites": "adamant", "skitarii": "cryptic",
           "sharpshooter": "veteran", "preacher": "zealot", "psykinetic": "psyker", "skullbreaker": "ogryn"}
ROMAN = {1: "I", 2: "II", 3: "III", 4: "IV", 5: "V"}
SLOTS = {"slot_primary": "Melee", "slot_secondary": "Ranged", "slot_attachment_1": "Curio 1",
         "slot_attachment_2": "Curio 2", "slot_attachment_3": "Curio 3"}
TALENT_GROUPS = (("ability", "Ability"), ("ability_modifier", "Ability modifiers"), ("tactical", "Blitz"),
                 ("aura", "Aura"), ("keystone", "Keystone"), ("keystone_modifier", "Keystone modifiers"),
                 ("default", "Talents"), ("stat", "Stat boosts"))
EXPORT_HINT = "In the game, press F8 and then Export Loadouts."


def load_json(path):
    """The file's contents, or {} if it's missing or was cut short."""
    try:
        return json.loads(Path(path).read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return {}


NAMES = load_json(NAMES_PATH)
ITEM_NAMES = NAMES.get("traits_and_perks", {})


def pretty(internal_id):
    """A readable stand-in for an id with no display name."""
    return str(internal_id).rsplit("/", 1)[-1].replace("_", " ")


def disp(item_id):
    """In-game name. Perks have no name of their own, so the game shows their description
    ('+10% Ranged Weak Spot Damage'). The value placeholder is stripped from it here."""
    entry = ITEM_NAMES.get(item_id) or {}
    if entry.get("name"):
        return entry["name"]
    description = entry.get("description")
    if description:
        return re.sub(r"\s+by$", "", " ".join(re.sub(r'"[a-z_]+:undefined"', "", description).split()))
    return None


def tier(rarity):
    return ROMAN.get(rarity, "")


def class_name(archetype):
    return CLASS_NAMES.get(archetype, str(archetype))


def resolve_class(text):
    text = text.lower()
    return ALIASES.get(text, text)


def pick_character(data, class_text, character=None):
    wanted = resolve_class(class_text)
    matches = [c for c in data["characters"] if c["archetype"] == wanted]
    if not matches:
        have = ", ".join(sorted(class_name(c["archetype"]).lower() for c in data["characters"]))
        sys.exit(f"No {class_text} character in loadouts.json. It has: {have}.")
    if character:
        named = [c for c in matches if c["name"].lower() == character.lower()]
        if not named:
            sys.exit(f"No {class_text} named {character}. Yours: {', '.join(c['name'] for c in matches)}.")
        return named[0]
    if len(matches) > 1:
        print(f"More than one {class_text}: {', '.join(c['name'] for c in matches)}. Using the first one; "
              "--character picks another.", file=sys.stderr)
    return matches[0]


def pick_build(character, which=None):
    """Returns (label, talents, slots). which: None for the active preset, 'equipped', or a slot number."""
    if which == "equipped":
        return "equipped now", character["equipped"]["talents"], character["equipped"]["slots"]
    presets = character["presets"]
    if which is None:
        preset = next((p for p in presets if p.get("active")), None)
        if not preset:
            sys.exit("This character has no active preset. Give a preset number, or 'equipped'.")
    else:
        try:
            number = int(which)
        except ValueError:
            sys.exit(f"'{which}' isn't a preset number or 'equipped'.")
        if not 1 <= number <= len(presets):
            sys.exit(f"{character['name']} has {len(presets)} presets, so {number} doesn't exist.")
        preset = presets[number - 1]
    label = f"preset {preset['slot_number']}" + (" (active)" if preset.get("active") else "")
    return label, preset["talents"], preset["loadout"]


def stat_label(name):
    match = re.search(r"_m\d+_(.+?)(?:_stat)?$", name) or re.search(r"([^_]+)(?:_stat)?$", name)
    return match.group(1).replace("_", " ")


def item_lines(slot, item):
    name = (item.get("display_name_localized") or pretty(item.get("name", "unknown"))).strip()
    lines = [f"{SLOTS.get(slot, pretty(slot))}: {name}"]
    if item.get("missing"):
        lines[0] += "  (no longer in your inventory)"
    for entry in item.get("traits") or []:
        value = f" ({entry['value']:g})" if isinstance(entry.get("value"), (int, float)) else ""
        lines.append(f"  Blessing: {disp(entry.get('id')) or pretty(entry.get('id'))} {tier(entry.get('rarity'))}".rstrip() + value)
    for entry in item.get("perks") or []:
        lines.append(f"  Perk: {disp(entry.get('id')) or pretty(entry.get('id'))} {tier(entry.get('rarity'))}".rstrip())
    stats = [f"{stat_label(s['name'])} {100 * s['value']:.0f}%" for s in item.get("base_stats") or []]
    if stats:
        lines.append("  Stats: " + ", ".join(stats))
    return lines


def talent_lines(talents):
    lines = []
    known = {key for key, _ in TALENT_GROUPS}
    extra = sorted({str(t.get("node_type")) for t in talents if t.get("node_type") not in known})
    groups = list(TALENT_GROUPS) + [(key, pretty(key).capitalize()) for key in extra]
    for key, title in groups:
        counts = Counter(t.get("name") or pretty(t.get("talent")) for t in talents if str(t.get("node_type")) == key)
        if counts:
            names = [name if n == 1 else f"{name} x{n}" for name, n in sorted(counts.items())]
            lines.append(f"  {title}: " + ", ".join(names))
    return lines


def build_lines(character, label, talents, slots, exported_at):
    lines = [f"{character['name']} ({class_name(character['archetype'])}, level {character['level']}), {label}",
             f"Exported {exported_at}", "", "Talents"]
    lines += talent_lines(talents)
    lines.append("")
    for slot in sorted(slots, key=lambda s: (list(SLOTS).index(s) if s in SLOTS else len(SLOTS), s)):
        lines += item_lines(slot, slots[slot])
    if not NAMES:
        lines += ["", f"loc_names.json is missing, so some names are internal ones. {EXPORT_HINT}"]
    return lines


def print_safely():
    """Names can be in any language, and a Windows console can't always show them. Don't crash on it."""
    for stream in (sys.stdout, sys.stderr):
        if hasattr(stream, "reconfigure"):
            stream.reconfigure(errors="replace")


def main():
    print_safely()
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("class_name", nargs="?", metavar="class", help="the character's class")
    parser.add_argument("which", nargs="?", help="a preset number, or 'equipped'. Default: the active preset")
    parser.add_argument("--list", action="store_true", help="list your characters")
    parser.add_argument("--character", help="which character, if you have two of a class")
    args = parser.parse_args()

    data = load_json(LOADOUTS_PATH)
    if not data.get("characters"):
        sys.exit(f"No builds in {LOADOUTS_PATH}. {EXPORT_HINT}")
    if args.list or not args.class_name:
        for c in data["characters"]:
            print(f"{class_name(c['archetype']):10} {c['name']:24} level {c['level']:3}  {len(c['presets'])} presets")
        print(f"Exported {data.get('exported_at')}")
        return
    character = pick_character(data, args.class_name, args.character)
    label, talents, slots = pick_build(character, args.which)
    print("\n".join(build_lines(character, label, talents, slots, data.get("exported_at"))))


if __name__ == "__main__":
    main()
