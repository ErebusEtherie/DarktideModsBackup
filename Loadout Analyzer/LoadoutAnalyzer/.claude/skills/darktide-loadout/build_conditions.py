"""Classify what each talent, blessing and perk in a saved build needs in order to be active.

usage: build_conditions.py <class> <slot|active> [--all] [--why]
       --all also lists always-on effects, --why names the template and text behind each STATE and ALLIES
       build_conditions.py --check                           (known answers, read from the game source)

Reads loadouts.json for the build, and the game source for what its buff templates do.
The source is a checkout of https://github.com/Aussiemon/Darktide-Source-Code. Set DARKTIDE_SOURCE to
its folder, or keep it as Darktide-Source-Code inside the mod folder or next to it.
Each effect gets one or more kinds:
  ALWAYS    no condition found
  WHILE     a named game condition, e.g. while the weapon is wielded
  STATE     depends on a player resource: health, toughness, peril, heat, ammo, stamina
  STACKS    has stacks, listed with what gains them
  EVENT     triggered by a game event, e.g. on_kill
  ALLIES    depends on teammates in coherency
This reads source text, so it finds what the code mentions, not what it means. Check anything
you act on against the template it names. UNRESOLVED means no template was matched.
"""
import json, os, re, sys
from pathlib import Path

MOD = Path(__file__).resolve().parents[3]


def find_source():
    configured = os.environ.get("DARKTIDE_SOURCE")
    folders = [Path(configured)] if configured else [MOD / "Darktide-Source-Code", MOD.parent / "Darktide-Source-Code"]
    for folder in folders:
        for scripts in (folder / "scripts", folder):
            if (scripts / "settings/buff").is_dir():
                return scripts
    sys.exit(f"Game source not found in {', '.join(map(str, folders))}. Clone "
             "https://github.com/Aussiemon/Darktide-Source-Code and set DARKTIDE_SOURCE to its folder.")


if __name__ == "__main__" and ("-h" in sys.argv or "--help" in sys.argv):
    print(__doc__)
    sys.exit(0)

SRC = find_source()
BUFF_DIRS = [SRC / "settings/buff"]
TRAIT_DIRS = [SRC / "settings/equipment/weapon_traits", SRC / "settings/equipment/gadget_traits"]
MAX_CHILD_DEPTH = 2
SHOW_WHY = "--why" in sys.argv

STATE_SIGNALS = {
    "health": r"health_extension:|:damage_taken\(|current_health|max_wounds|current_wounds|health_percent",
    "toughness": r"toughness_extension|current_toughness|toughness_percent|remaining_toughness",
    "peril": r"warp_charge|WarpCharge",
    "heat": r"overheat|Overheat|heat_percent",
    "ammo": r"Ammo\.|current_ammunition|ammo_percent|clip_ammo",
    "stamina": r"stamina_component|Stamina\.current|current_fraction",
    "souls/resource": r"talent_resource|specialization_resource",
}
ALLY_SIGNAL = r"coherency|num_units_in_coherency|in_coherence"


def blocks_after(text, start):
    """Text of the {...} that opens at or after start, skipping strings and comments."""
    i = text.find("{", start)
    if i < 0:
        return ""
    depth, j, n = 0, i, len(text)
    while j < n:
        c = text[j]
        if c == '"':
            j += 1
            while j < n and text[j] != '"':
                j += 2 if text[j] == "\\" else 1
        elif text.startswith("--", j):
            j = text.find("\n", j)
            if j < 0:
                break
        elif c == "{":
            depth += 1
        elif c == "}":
            depth -= 1
            if depth == 0:
                return text[i:j + 1]
        j += 1
    return text[i:]


def read(path):
    return path.read_text(encoding="utf-8-sig", errors="replace")


def local_functions(text):
    """name -> body, for 'local function x' and 'local x = function', ended by a column-0 'end'."""
    out = {}
    for m in re.finditer(r"^local (?:function (\w+)|(\w+) = function)\b", text, re.M):
        end = re.compile(r"^end\b", re.M).search(text, m.end())
        out[m.group(1) or m.group(2)] = text[m.end():end.start() if end else m.end()]
    for m in re.finditer(r"^function (\w+)\(", text, re.M):
        end = re.compile(r"^end\b", re.M).search(text, m.end())
        out[m.group(1)] = text[m.end():end.start() if end else m.end()]
    return out


def load_templates():
    templates = {}
    for directory in BUFF_DIRS:
        for path in directory.rglob("*.lua"):
            text = read(path)
            helpers = local_functions(text)
            for m in re.finditer(r"^(?:templates|\w*templates\w*)\.(\w+) = (table\.clone\((?:\w+\.)?(\w+)\)|\{)", text, re.M):
                name, clone_of = m.group(1), m.group(3)
                if clone_of:
                    templates[name] = {"name": name, "file": path, "clone_of": clone_of, "text": "", "helpers": helpers}
                else:
                    templates[name] = {"name": name, "file": path, "text": blocks_after(text, m.start(2)), "helpers": helpers}
    for t in templates.values():
        source = t
        for _ in range(4):
            if source["text"] or "clone_of" not in source or source["clone_of"] not in templates:
                break
            source = templates[source["clone_of"]]
        t["text"], t["helpers"] = source["text"], source["helpers"]
    return templates


def code_of(text):
    """Template text without what only looks like behaviour: related_talents lists talent
    names, and fetching an extension doesn't mean the effect uses it."""
    m = re.search(r"related_talents = \{", text)
    while m:
        text = text[:m.start()] + text[m.start() + len(blocks_after(text, m.start())) + len("related_talents = "):]
        m = re.search(r"related_talents = \{", text)
    return re.sub(r"^.*ScriptUnit\.\w*extension.*$", "", text, flags=re.M)


def with_helpers(template):
    """The template's code plus the bodies of local functions it calls, one level down."""
    text = code_of(template["text"])
    parts = [text]
    for name, body in template["helpers"].items():
        if re.search(r"\b" + re.escape(name) + r"\b", text):
            parts.append(code_of(body))
    return "\n".join(parts)


def analyze_template(template, templates, depth=0, seen=None):
    seen = seen if seen is not None else set()
    seen.add(template["name"])
    full = with_helpers(template)
    head = template["text"]
    found = {"state": set(), "while": set(), "events": set(), "checks": set(), "allies": False,
             "max_stacks": None, "duration": None, "stats": set(), "children": []}

    found["why"] = []
    for state, pattern in STATE_SIGNALS.items():
        m = re.search(pattern, full)
        if m:
            found["state"].add(state)
            found["why"].append(f"{state}: {template['name']} uses '{m.group(0)}'")
    m = re.search(ALLY_SIGNAL, full)
    found["allies"] = bool(m)
    if m:
        found["why"].append(f"allies: {template['name']} uses '{m.group(0)}'")
    found["while"].update(re.findall(r"ConditionalFunctions\.(\w+)", head))
    found["checks"].update(re.findall(r"CheckProcFunctions\.(\w+)", head))
    found["events"].update(re.findall(r"\[proc_events\.(\w+)\]", head))
    found["stats"].update(re.findall(r"\[(?:stat_buffs|buff_stat_buffs)\.(\w+)\]", head))

    m = re.search(r"^\s*max_stacks = ([\w.]+)", head, re.M)
    if m:
        found["max_stacks"] = m.group(1)
    m = re.search(r"^\s*duration = ([\w.]+)", head, re.M)
    if m:
        found["duration"] = m.group(1)

    if depth < MAX_CHILD_DEPTH:
        for literal in re.findall(r'"(\w+)"', full):
            child = templates.get(literal)
            if child and literal not in seen:
                found["children"].append(analyze_template(child, templates, depth + 1, seen))
    found["name"] = template["name"]
    return found


def flatten(found):
    """Every template in a tree, parent first."""
    out = [found]
    for child in found["children"]:
        out.extend(flatten(child))
    return out


def stack_count(value):
    try:
        return int(value)
    except (TypeError, ValueError):
        return value


def summarize(found):
    """Readable kinds for one effect, from its template and everything it applies."""
    nodes = flatten(found)
    kinds = []
    state = sorted(set().union(*[n["state"] for n in nodes]))
    if state:
        kinds.append("STATE " + ", ".join(state))
    conditions = sorted(set().union(*[n["while"] for n in nodes]))
    if conditions:
        kinds.append("WHILE " + ", ".join(conditions))
    events = sorted(set().union(*[n["events"] for n in nodes]))
    checks = sorted(set().union(*[n["checks"] for n in nodes]))
    stacks = [(n["name"], stack_count(n["max_stacks"])) for n in nodes if n["max_stacks"] not in (None, "1")]
    if stacks:
        kinds.append("STACKS " + ", ".join(f"{name} max {value}" for name, value in stacks))
    if events or checks:
        kinds.append("EVENT " + ", ".join(events) + (" [" + ", ".join(checks) + "]" if checks else ""))
    if any(n["allies"] for n in nodes):
        kinds.append("ALLIES")
    if not kinds:
        kinds.append("ALWAYS")
    if SHOW_WHY:
        kinds += ["  why " + why for n in nodes for why in n["why"]]
    return kinds


def talent_templates(archetype, talent):
    """Buff templates a talent applies, from its passive and coherency entries."""
    path = SRC / f"settings/ability/archetype_talents/talents/{archetype}_talents.lua"
    text = read(path)
    m = re.search(r"^\s*" + re.escape(talent) + r" = \{", text, re.M)
    if not m:
        return None
    block = blocks_after(text, m.start())
    names = []
    for key in ("passive", "coherency"):
        for k in re.finditer(r"\b" + key + r" = \{", block):
            part = blocks_after(block, k.start())
            names += re.findall(r'buff_template_name = "(\w+)"', part)
            sub = re.search(r"buff_template_name = \{", part)
            if sub:
                names += re.findall(r'"(\w+)"', blocks_after(part, sub.start()))
    rules = re.findall(r'special_rule_name = "(\w+)"', block)
    return list(dict.fromkeys(names)), rules


def load_trait_buffs():
    """trait template name -> buff template names."""
    out = {}
    for directory in TRAIT_DIRS:
        for path in directory.glob("*.lua"):
            text = read(path)
            for m in re.finditer(r"^\w+\.(\w+) = \{", text, re.M):
                block = blocks_after(text, m.start())
                b = re.search(r"^\tbuffs = \{", block, re.M)
                if b:
                    inner = blocks_after(block, b.start())
                    out[m.group(1)] = re.findall(r"^\t\t(\w+) = \{", inner, re.M)
    return out


def words(name):
    return set(re.sub(r"increased", "increase", name).split("_"))


def resolve_trait(item_id, trait_buffs):
    """Master item ids don't carry the template name in the dump, so match on the words in it."""
    parts = item_id.split("/")
    folder, leaf = parts[-2], parts[-1]
    direct = [f"weapon_trait_{folder}_{leaf}", f"{leaf}", f"weapon_trait_{leaf}"]
    for name in direct:
        if name in trait_buffs:
            return name
    wanted = words(leaf)
    best, best_score = None, 0
    prefix = folder.replace("_common", "")
    for name in trait_buffs:
        if prefix not in name:
            continue
        score = len(wanted & words(name)) / max(1, len(wanted))
        if score > best_score:
            best, best_score = name, score
    return best if best_score >= 0.75 else None


def load_build(archetype, slot):
    path = MOD / "loadouts.json"
    if not path.exists():
        sys.exit(f"{path} not found. In-game, press Export Loadouts in the Loadout Analyzer window.")
    doc = json.loads(path.read_text(encoding="utf-8"))
    for character in doc["characters"]:
        if character["archetype"] != archetype or not character["presets"]:
            continue
        for preset in character["presets"]:
            if (slot == "active" and preset.get("active")) or preset["slot_number"] == slot:
                return character, preset
    return None, None


def report(archetype, slot, show_all):
    character, preset = load_build(archetype, slot)
    if not preset:
        sys.exit(f"no {archetype} build with slot {slot} in loadouts.json")
    templates = load_templates()
    trait_buffs = load_trait_buffs()
    print(f"{character['name']} ({archetype}), preset {preset['slot_number']}\n")

    rows = []
    for talent in preset["talents"]:
        if talent.get("node_type") == "stat":
            continue
        result = talent_templates(archetype, talent["talent"])
        if result is None:
            rows.append(("talent", talent.get("name") or talent["talent"], ["UNRESOLVED"]))
            continue
        names, rules = result
        kinds = []
        for name in names:
            if name in templates:
                kinds += summarize(analyze_template(templates[name], templates))
            else:
                kinds.append("UNRESOLVED " + name)
        if not names:
            kinds.append("ability or rule, no buff template: " + (", ".join(rules) or talent["talent"]))
        rows.append(("talent", talent.get("name") or talent["talent"], kinds))

    for slot_name, item in sorted(preset["loadout"].items()):
        for entry in (item.get("traits") or []) + (item.get("perks") or []):
            trait = resolve_trait(entry["id"], trait_buffs)
            label = f"{slot_name.replace('slot_', '')}: {entry['id'].split('/')[-1]}"
            if not trait:
                rows.append(("item", label, ["UNRESOLVED"]))
                continue
            kinds = []
            for name in trait_buffs[trait]:
                kinds += summarize(analyze_template(templates[name], templates)) if name in templates else ["UNRESOLVED " + name]
            rows.append(("item", label, kinds))

    hidden = 0
    for _, label, kinds in rows:
        unique = list(dict.fromkeys(kinds))
        if not show_all and unique == ["ALWAYS"]:
            hidden += 1
            continue
        print(label)
        for kind in unique:
            print("    " + kind)
    if hidden:
        print(f"\n({hidden} always-on effects hidden, --all shows them)")


def check():
    templates = load_templates()
    trait_buffs = load_trait_buffs()
    failures = 0

    def expect(name, condition):
        nonlocal failures
        if not condition:
            failures += 1
        print(("ok   " if condition else "FAIL ") + name)

    martyrdom = " ".join(summarize(analyze_template(templates["zealot_martyrdom_toughness_modifier"], templates)))
    expect("Martyrdom toughness depends on health", "STATE health" in martyrdom)
    focus = analyze_template(templates["veteran_snipers_focus"], templates)
    expect("Marksman's Focus triggers on hits", "on_hit" in focus["events"])
    expect("Marksman's Focus has stacks", any("STACKS" in k and "stat_buff" in k for k in summarize(focus)))
    expect("Psyker souls use a resource", "souls/resource" in analyze_template(templates["psyker_souls"], templates)["state"]
           or any("psyker_souls" in n["name"] for n in flatten(analyze_template(templates["psyker_souls"], templates))))
    names, _ = talent_templates("zealot", "zealot_martyrdom")
    expect("zealot_martyrdom applies zealot_martyrdom_base", "zealot_martyrdom_base" in names)
    expect("bespoke blessing resolves", resolve_trait("content/items/traits/bespoke_lasgun_p1/stacking_crit_chance_on_weakspot", trait_buffs) is not None)
    expect("perk resolves despite 'increase' vs 'increased'", resolve_trait("content/items/perks/ranged_common/wield_increase_weakspot_damage", trait_buffs) is not None)
    sys.exit(1 if failures else 0)


if __name__ == "__main__":
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    if "--check" in sys.argv:
        check()
    if len(args) != 2:
        sys.exit(__doc__)
    report(args[0], "active" if args[1] == "active" else int(args[1]), "--all" in sys.argv)
