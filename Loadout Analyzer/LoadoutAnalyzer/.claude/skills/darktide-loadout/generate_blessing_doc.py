"""Generate docs/weapon_blessings/: one page per weapon family, listing every blessing with its in-game
name, description, the value of each tier (1 = base, 4 = max) and what its buffs do.

usage: generate_blessing_doc.py       (rerun after a game update, and after Export Loadouts)

Needs luajit on the PATH, the game source (see build_conditions.py) and loc_names.json (written by
Export Loadouts in the mod window). loadouts.json is optional: it names the weapons you own.
dump_blessings.lua runs the game's own trait and buff template files, so tier values are computed by
the same rules as the game (scripts/utilities/trait_value_parser.lua). The master item data is not in
the source, so a name is matched to its template by the leaf of the item id, then by the words in it
and the placeholders in its description. Matches that were not exact are marked on the page.
"""
import json
import re
import subprocess
import sys
import tempfile
from pathlib import Path

if "-h" in sys.argv or "--help" in sys.argv:
    print(__doc__)
    sys.exit(0)

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_conditions as bc

MOD = bc.MOD
SRC = bc.SRC  # <game>/scripts
OUT_DIR = MOD / "docs" / "weapon_blessings"
LUA = Path(__file__).resolve().parent / "dump_blessings.lua"
TIERS = (1, 2, 3, 4)
HELPERS = {
    "conditional_functions": "settings/buff/helper_functions/conditional_functions.lua",
    "check_proc_functions": "settings/buff/helper_functions/check_proc_functions.lua",
    "buff_utils": "settings/buff/buff_utils.lua",
    "shared_buff_functions": "settings/buff/helper_functions/shared_buff_functions.lua",
}


# --------------------------------------------------------------------------------------------- inputs
def run_dump():
    with tempfile.TemporaryDirectory() as tmp:
        out = Path(tmp) / "blessings.json"
        proc = subprocess.run(["luajit", str(LUA), str(SRC.parent), str(out)], capture_output=True, text=True)
        sys.stderr.write(proc.stderr)
        if proc.returncode != 0 or not out.exists():
            sys.exit("dump_blessings.lua failed")
        data = json.loads(out.read_text(encoding="utf-8"))
    if data["errors"]:
        sys.exit("the game files did not all load: " + "; ".join(data["errors"]))
    return data["traits"]


# Item folders whose trait template file has another name.
FAMILY_ALIASES = {
    "ogryn_pickaxe_p1": "ogryn_pickaxe_2h_p1",
    "ogryn_slabshield_p1": "ogryn_powermaul_slabshield_p1",
    "rippergun_p1": "ogryn_rippergun_p1",
    "thumper_p1": "ogryn_thumper_p1",
    "thumper_p2": "ogryn_thumper_p2",
    "thumper_p3": "ogryn_thumper_p3",
}


# Item leaf -> the end of its template's name, where the two share neither words nor placeholders.
# Each is checked on the family page by the description filled in with that template's numbers.
LEAF_ALIASES = {
    "power_bonus_on_chained_weakspot_hits": "chained_weakspot_hits_increases_power",
    "crit_chance_on_chained_weakspot_hits": "chained_weakspot_hits_increases_crit_chance",
    "ammo_spent_from_reserve_on_crit": "ammo_from_reserve_on_crit",
    "rend_armor_on_charged_shots": "targets_receive_rending_debuff_on_charged_shots",
    "armor_rend_on_activated_attacks": "targets_receive_rending_debuff_on_weapon_special_attacks",
    "regain_toughness_on_multiple_hits_by_weapon_special": "regain_toughness_on_multiple_hits_by_weapon_special",
}


def load_names():
    path = MOD / "loc_names.json"
    if not path.exists():
        sys.exit(f"{path} not found. In-game, press Export Loadouts in the Loadout Analyzer window.")
    entries = json.loads(path.read_text(encoding="utf-8"))["traits_and_perks"]
    out = {}
    for item_id, e in entries.items():
        m = re.match(r"content/items/traits/bespoke_(\w+)/(\w+)$", item_id)
        if m and e.get("item_type") == "TRAIT":
            out[(FAMILY_ALIASES.get(m.group(1), m.group(1)), m.group(2))] = {"item_id": item_id, "name": e.get("name") or m.group(2), "description": e.get("description") or ""}
    return out


def load_weapon_names():
    path = MOD / "loadouts.json"
    names = {}
    if not path.exists():
        return names

    def walk(o):
        if isinstance(o, dict):
            if o.get("weapon_template") and o.get("display_name_localized"):
                names[o["weapon_template"]] = str(o["display_name_localized"]).strip()
            for v in o.values():
                walk(v)
        elif isinstance(o, list):
            for v in o:
                walk(v)

    walk(json.loads(path.read_text(encoding="utf-8")))
    return names


def weapon_marks():
    """family -> (kind, [template names]) from the weapon template files."""
    out = {}
    for path in sorted((SRC / "settings/equipment/weapon_templates").rglob("*.lua")):
        m = re.match(r"^(\w+_p\d+)_m(\d+)$", path.stem)
        if not m:
            continue
        text = path.read_text(encoding="utf-8-sig", errors="replace")
        kw = re.search(r"weapon_template\.keywords = \{\s*\"(\w+)\"", text)
        kind = kw.group(1) if kw and kw.group(1) in ("melee", "ranged") else None
        entry = out.setdefault(m.group(1), [kind, []])
        entry[0] = entry[0] or kind
        entry[1].append(path.stem)
    return out


# ------------------------------------------------------------------------------------------- matching
def words(name):
    name = name.replace("increased", "increase").replace("continous", "continuous").replace("reload_speed", "reload_speed")
    return set(name.split("_"))


def keys_of(entry):
    return set(re.findall(r"(\w+):undefined", entry["description"]))


def match_all(names, families):
    """Pair every item with a template. Returns {(family, leaf): (suffix, how)}.

    1. The leaf of the item id equals the template's name.
    2. Both sit unpaired in the same family and use the same description placeholders as the
       template's format values. The same pairing seen in other families counts for more, because
       Fatshark renamed the item and the template differently in the same way across weapons.
    """
    result, free_items, free_templates = {}, {}, {}
    for family in set(families) | {f for f, _ in names}:
        templates = families.get(family, {})
        for (f, leaf), e in names.items():
            if f != family:
                continue
            if leaf in templates:
                result[(family, leaf)] = (leaf, "exact")
            else:
                free_items[(family, leaf)] = e
        used = {v[0] for (f, _), v in result.items() if f == family}
        for suffix, trait in templates.items():
            if suffix not in used:
                free_templates[(family, suffix)] = trait

    for (family, leaf), e in list(free_items.items()):
        tail = LEAF_ALIASES.get(leaf)
        hit = next((t for (tf, t) in free_templates if tf == family and tail and t.endswith(tail)), None)
        if hit:
            result[(family, leaf)] = (hit, "a name alias")
            del free_templates[(family, hit)]
            del free_items[(family, leaf)]

    def compatible(entry, trait):
        want, have = keys_of(entry), set((trait.get("format_values") or {}).keys())
        return want == have

    affinity = {}
    for (family, leaf), e in free_items.items():
        for (tf, suffix), trait in free_templates.items():
            if tf == family and compatible(e, trait):
                affinity[(leaf, suffix)] = affinity.get((leaf, suffix), 0) + 1
    pairs = []
    for (family, leaf), e in free_items.items():
        for (tf, suffix), trait in free_templates.items():
            if tf != family or not compatible(e, trait):
                continue
            a, b = words(leaf), words(suffix)
            sim = len(a & b) / max(1, len(a | b))
            pairs.append((affinity[(leaf, suffix)] + sim, family, leaf, suffix))
    for score, family, leaf, suffix in sorted(pairs, reverse=True):
        if (family, leaf) in result or (family, suffix) not in free_templates:
            continue
        result[(family, leaf)] = (suffix, f"placeholders and {int(score)} families")
        del free_templates[(family, suffix)]
    return result


# ------------------------------------------------------------------------------------------ rendering
class Functions:
    """Source text of every function a page points at, written once to functions.md."""

    def __init__(self):
        self.items = {}
        self.cache = {}

    def lines(self, rel):
        if rel not in self.cache:
            path = (SRC.parent if rel.startswith("scripts/") else SRC) / rel
            self.cache[rel] = path.read_text(encoding="utf-8-sig", errors="replace").splitlines() if path.exists() else []
        return self.cache[rel]

    def inline(self, ref):
        _, file, span = ref.split(":", 2)
        file = file.replace("\\", "/")
        a, b = (int(x) for x in span.split("-"))
        anchor = "f-" + re.sub(r"\W+", "-", file.rsplit("/", 1)[-1].removesuffix(".lua")) + f"-{a}"
        if anchor not in self.items:
            body = self.lines(file)[a - 1:b]
            self.items[anchor] = (f"{file}:{a}-{b}", body)
        return f"[source](functions.md#{anchor})", anchor

    def helper(self, module, name):
        name = name.removesuffix("()")
        rel = HELPERS.get(module)
        anchor = f"h-{module}-{name}"
        if rel and anchor not in self.items:
            lines = self.lines(rel)
            start = next((i for i, l in enumerate(lines) if re.match(rf"^(?:\w+\.)?{re.escape(name)} = function|^function \w+[.:]{re.escape(name)}\b|^local function {re.escape(name)}\b", l)), None)
            if start is None:
                return None
            end = next((i for i in range(start, len(lines)) if lines[i].rstrip() == "end" or lines[i].startswith("end,") or lines[i].rstrip() == "end,"), start)
            self.items[anchor] = (f"{rel}:{start + 1}-{end + 1}", lines[start:end + 1])
        return anchor if anchor in self.items else None


def flatten(value, prefix=""):
    """Yields (path, leaf) for nested tables. Lists of tables get [i] paths."""
    if isinstance(value, dict):
        for k in sorted(value):
            yield from flatten(value[k], f"{prefix}.{k}" if prefix else str(k))
    elif isinstance(value, list):
        if not value:
            yield prefix, "{}"
        for i, v in enumerate(value, 1):
            yield from flatten(v, f"{prefix}[{i}]")
    else:
        yield prefix, value


def show(leaf, funcs):
    if isinstance(leaf, str) and leaf.startswith("fn:"):
        link, _ = funcs.inline(leaf)
        return f"function ({link})"
    if isinstance(leaf, str) and leaf.startswith("ref:"):
        ref = leaf[4:]
        module, _, name = ref.partition(".")
        anchor = funcs.helper(module, name) if name else None
        pretty = ref
        return f"`{pretty}`" + (f" ([source](functions.md#{anchor}))" if anchor else "")
    if isinstance(leaf, bool):
        return "true" if leaf else "false"
    return f"{leaf}"


def fmt_cell(leaf, funcs):
    text = show(leaf, funcs)
    return text.replace("|", "\\|")


def classify(buffs):
    """Tags from what the buff templates contain, plus how the mod will count the blessing."""
    tags, grants, passive = [], False, True
    for entry in buffs.values():
        base = entry.get("base")
        if not isinstance(base, dict):
            continue
        flat = dict(flatten(base))
        over = dict(flatten(entry.get("overrides", [])))
        keys = set(flat) | {re.sub(r"^\[\d\]\.?", "", p) for p in over}
        cls = base.get("class_name", "buff")
        if cls != "buff":
            tags.append(cls)
            passive = False
        for k in ("proc_events", "add_child_proc_events"):
            if isinstance(base.get(k), dict):
                label = "adds a child stack on" if k.startswith("add_child") else "triggered by"
                tags += [f"{label} {e}" for e in sorted(base[k])]
                passive = False
        if base.get("child_buff_template"):
            passive = False
        if any(k.startswith(("duration", "lerp", "max_stacks", "cooldown", "active_duration", "update_func", "interval")) for k in keys):
            passive = False
        if any(k.startswith(("stat_buffs", "conditional_stat_buffs", "keywords", "conditional_keywords", "lerped_stat_buffs", "off_cooldown_keywords", "stepped", "proc_stat_buffs", "proc_keywords")) for k in keys):
            grants = True
        cond = base.get("conditional_stat_buffs_func") or base.get("conditional_keywords_func")
        if cond and cond != "ref:conditional_functions.is_item_slot_wielded":
            passive = False
    if passive and grants:
        how = "Passive: nothing switches it on or off while the weapon is wielded, so the report shows only what it added."
    elif grants:
        how = "Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added."
    else:
        how = "Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril)."
    return sorted(dict.fromkeys(tags)), how


GLANCE = re.compile(r"^(proc_events|add_child_proc_events|clear_child_stacks_proc_events|conditional_\w+_func|check_proc_func|conditional_proc_func|specific_check_proc_funcs|cooldown_duration|active_duration|duration|max_stacks|stacks_to_remove|"
                    r"stat_buffs|conditional_stat_buffs|proc_stat_buffs|lerped_stat_buffs|keywords|conditional_keywords|proc_keywords|off_cooldown_keywords|child_buff_template|"
                    r"num_stacks_on_proc|ammo_cost|chance|threshold|interval)\b")


def at_a_glance(buffs, funcs):
    """The fields that decide when a blessing works and what it grants, with the value on each tier."""
    out = []
    for name in sorted(buffs):
        entry = buffs[name]
        base = entry.get("base")
        if not isinstance(base, dict):
            continue
        over = entry.get("overrides") or []
        eff = []
        for t in range(4):
            d = dict(flatten(base))
            if isinstance(over, list) and t < len(over):
                d.update(dict(flatten(over[t])))
            eff.append(d)
        rows = []
        for path in sorted({p for d in eff for p in d}):
            if not GLANCE.match(path):
                continue
            vals = [d.get(path, "-") for d in eff]
            same = len({str(v) for v in vals}) == 1
            shown = show(vals[0], funcs) if same else " / ".join(show(v, funcs) for v in vals)
            rows.append(f"- `{path}`: {shown}" + ("" if same else "  (tier 1 / 2 / 3 / 4)"))
        if rows:
            out.append(f"Buff `{name}`:")
            out.append("")
            out += rows
            out.append("")
    return out


def render_buff(name, entry, funcs, buffs_all, seen, depth=0):
    out = []
    h = "####" if depth == 0 else "#####"
    base = entry.get("base")
    out.append(f"{h} Buff `{name}`")
    if not isinstance(base, dict):
        out.append("No template found in the weapon trait buff files.\n")
        return out
    rows = [(p, v) for p, v in flatten(base)]
    out.append("Template as defined in the game files (before any tier override):\n")
    for p, v in rows:
        out.append(f"- `{p}` = {show(v, funcs)}")
    overrides = entry.get("overrides") or []
    if overrides and isinstance(overrides, list):
        per = [dict(flatten(o)) for o in overrides]
        paths = sorted({p for d in per for p in d})
        varying = [p for p in paths if len({str(d.get(p)) for d in per}) > 1 or len(per) < 4]
        const = [p for p in paths if p not in varying]
        if varying:
            out.append("\nTier overrides that change (tier 1 = base, tier 4 = max):\n")
            out.append("| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |")
            out.append("|---|---|---|---|---|")
            for p in varying:
                out.append(f"| `{p}` | " + " | ".join(fmt_cell(d.get(p, "-"), funcs) for d in per) + " |")
        if const:
            out.append("\nTier overrides that are the same on every tier:\n")
            for p in const:
                out.append(f"- `{p}` = {fmt_cell(per[0][p], funcs)}")
    # buffs this one names (children, buffs it adds)
    related = []
    for _, v in rows:
        if isinstance(v, str) and v in buffs_all and v != name and v not in seen and v not in related:
            related.append(v)
    for r in related:
        seen.add(r)
    for r in related:
        if depth < 2:
            out.append("")
            out += render_buff(r, {"base": buffs_all[r], "overrides": []}, funcs, buffs_all, seen, depth + 1)
    out.append("")
    return out


def fill(description, values):
    return re.sub(r'"?(\w+):undefined"?', lambda m: str(values.get(m.group(1), m.group(0))), description)


def write_family(family, kind, marks, weapon_names, entries, buffs_all, funcs):
    lines = [f"# {family}", ""]
    lines.append(f"Kind: {kind or 'unknown'}. Weapons in the game files: " + (", ".join(f"`{m}`" + (f" ({weapon_names[m]})" if m in weapon_names else "") for m in marks) or "none (this source checkout has no weapon template for the family)") + ".")
    lines.append("")
    lines.append(f"{len(entries)} blessings. Tier 1 is the base value and tier 4 the maximum. Weapon names are only known for weapons in `loadouts.json`.")
    lines.append("")
    for e in sorted(entries, key=lambda e: e["name"].lower()):
        lines.append(f"## {e['name']}")
        lines.append("")
        lines.append(f"- Item: `{e['item_id']}`" if e.get("item_id") else "- Item: none in the exported item list (a template with no in-game name)")
        if not e["template"]:
            lines.append("- Trait template: none. The exported item list has this blessing, but this checkout of the game source has no template for it (the source can lag the live game, or the item is retired). Its numbers cannot be listed; the description is shown as the game stores it.")
            lines.append("")
            lines.append("> " + re.sub(r'"?(\w+):undefined"?', lambda m: "<" + m.group(1) + ">", e["description"]))
            lines.append("")
            lines.append("---")
            lines.append("")
            continue
        lines.append(f"- Trait template: `{e['template']}`" + (f" (paired by {e['how']}, because the item list does not name its template: check the numbers in game)" if e.get("how", "exact") != "exact" and e.get("item_id") else ""))
        tags, how = classify(e["trait"].get("buffs") or {})
        if tags:
            lines.append("- Mechanism: " + ", ".join(f"`{t}`" for t in tags))
        lines.append(f"- Loadout Analyzer: {how}")
        lines.append("")
        values = e["trait"].get("values") or []
        keys = sorted({k for v in values if isinstance(v, dict) for k in v})
        if e.get("description"):
            lines.append("In-game description, with each tier filled in:")
            lines.append("")
            for t in TIERS:
                v = values[t - 1] if t <= len(values) and isinstance(values[t - 1], dict) else {}
                lines.append(f"- Tier {t}: {fill(e['description'], v)}")
            lines.append("")
        else:
            lines.append("In-game description: none exported.\n")
        if keys:
            lines.append("| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |")
            lines.append("|---|---|---|---|---|")
            for k in keys:
                lines.append(f"| {k} | " + " | ".join(str(values[t - 1].get(k, "-")) for t in TIERS) + " |")
            lines.append("")
        glance = at_a_glance(e["trait"].get("buffs") or {}, funcs)
        if glance:
            lines.append("### At a glance (effective value on each tier)")
            lines.append("")
            lines += glance
        lines.append("### Full buff templates")
        lines.append("")
        seen = set((e["trait"].get("buffs") or {}).keys())
        for bname in sorted(e["trait"].get("buffs") or {}):
            lines += render_buff(bname, e["trait"]["buffs"][bname], funcs, buffs_all, seen)
        lines.append("---")
        lines.append("")
    (OUT_DIR / f"{family}.md").write_text("\n".join(lines), encoding="utf-8", newline="\n")


def main():
    traits = run_dump()
    names = load_names()
    weapon_names = load_weapon_names()
    marks = weapon_marks()
    funcs = Functions()
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    for old in OUT_DIR.glob("*.md"):
        old.unlink()

    buffs_all = {}
    for t in traits.values():
        for bname, b in (t.get("buffs") or {}).items():
            if isinstance(b.get("base"), dict):
                buffs_all[bname] = b["base"]
    # buffs that are only reachable as children: their base templates were not dumped separately
    families = {}
    for name, trait in traits.items():
        families.setdefault(trait["family"], {})[name.removeprefix(f"weapon_trait_bespoke_{trait['family']}_")] = trait

    all_matched = match_all(names, families)
    index_rows, unmatched_items, orphan_templates, fuzzy = [], [], [], []
    total = 0
    for family in sorted(set(families) | {f for f, _ in names}):
        templates = families.get(family, {})
        items = {leaf: e for (f, leaf), e in names.items() if f == family}
        matched = {leaf: v for (f, leaf), v in all_matched.items() if f == family}
        entries, used = [], set()
        for leaf, e in items.items():
            if leaf in matched:
                suffix, how = matched[leaf]
                used.add(suffix)
                entries.append({**e, "template": f"weapon_trait_bespoke_{family}_{suffix}", "trait": templates[suffix], "how": how})
                if how != "exact":
                    fuzzy.append((family, leaf, suffix, how))
            else:
                unmatched_items.append((family, leaf, e["name"]))
                entries.append({**e, "template": None, "trait": {"values": []}, "how": "none"})
        for suffix, trait in templates.items():
            if suffix not in used:
                orphan_templates.append((family, suffix))
                entries.append({"item_id": None, "name": f"(no in-game name) {suffix}", "description": "", "template": f"weapon_trait_bespoke_{family}_{suffix}", "trait": trait, "how": "exact"})
        if not entries:
            continue
        kind, family_marks = marks.get(family, (None, []))
        write_family(family, kind, family_marks, weapon_names, entries, buffs_all, funcs)
        total += len(entries)
        index_rows.append((family, kind, len(entries), family_marks))

    # functions.md
    lines = ["# Functions used by the weapon blessings", "",
             "Source text of every function the blessing pages point at, copied from the game files. Each is written once.", ""]
    for anchor in sorted(funcs.items):
        where, body = funcs.items[anchor]
        lines += [f'<a id="{anchor}"></a>', f"## `{where}`", "", "```lua", *body, "```", ""]
    (OUT_DIR / "functions.md").write_text("\n".join(lines), encoding="utf-8", newline="\n")

    # index
    idx = ["# Weapon blessings", "",
           "Every weapon blessing in the game files, with its in-game name and description, and the value of each tier. "
           "Tier 1 is the base value and tier 4 is the maximum. Generated by `.claude/skills/darktide-loadout/generate_blessing_doc.py`; do not edit by hand.", "",
           "How to read a page: the description is the game's own English text with its placeholders filled by the game's own formatting rules. "
           "\"How it works\" is read from the buff templates (what triggers it, what it grants, what changes per tier) and links to the source of each function. "
           "The last line of each blessing says how Loadout Analyzer counts it.", "",
           f"{total} entries in {len(index_rows)} weapon families.", "",
           "| Family | Kind | Blessings | Weapons |", "|---|---|---|---|"]
    for family, kind, n, family_marks in index_rows:
        idx.append(f"| [{family}]({family}.md) | {kind or '?'} | {n} | " + ", ".join(weapon_names.get(m, m) for m in family_marks) + " |")
    idx += ["", "Links to `functions.md` (the source text of each function) work only where it was generated: the release zip leaves it out, "
            "so rerun the generator with a source checkout to get it.", ""]
    if fuzzy:
        idx += ["## Matched by words, not by name", "",
                "The item list does not say which template an item uses, so these were paired by the words in their ids and the placeholders in their descriptions. Check the numbers in game.", ""]
        idx += [f"- {f}: `{leaf}` -> `{s}` ({how})" for f, leaf, s, how in fuzzy]
        idx.append("")
    if unmatched_items:
        idx += ["## Items with no template", "", "In the exported item list but not matched to any template:", ""]
        idx += [f"- {f}: `{leaf}` ({name})" for f, leaf, name in unmatched_items]
        idx.append("")
    if orphan_templates:
        idx += ["## Templates with no in-game item", "",
                "Defined in the game files but not in the exported item list (unreleased, removed or renamed). Listed on their family pages as `(no in-game name)`.", ""]
        idx += [f"- {f}: `{s}`" for f, s in orphan_templates]
        idx.append("")
    (OUT_DIR / "index.md").write_text("\n".join(idx), encoding="utf-8", newline="\n")
    print(f"{total} entries, {len(index_rows)} families, {len(funcs.items)} functions, {len(fuzzy)} fuzzy, "
          f"{len(unmatched_items)} unmatched items, {len(orphan_templates)} templates without items")


if __name__ == "__main__":
    main()
