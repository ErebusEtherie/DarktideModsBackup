"""Print one character's loadout (preset or equipped) from loadouts.json as JSON.

For a readable version, use la_build.py in the mod folder.

usage: extract.py <class> [slot_number|equipped]
       extract.py --pool <weapon_template>   # every blessing/perk that can roll on a weapon, with display names
  class         internal or display name: psyker, ogryn, veteran, zealot, broker/scum, adamant/arbites, cryptic/skitarii
  slot_number   1-based preset position (default: the active preset)
  --list        list classes and preset counts
"""
import json, sys
from pathlib import Path

MOD = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(MOD))  # python -I leaves the script's folder off the path
from la_build import ITEM_NAMES as ID_NAMES, LOADOUTS_PATH as PATH, NAMES, disp, pick_build, pick_character

def short(s):
    return s.rsplit("/", 1)[-1] if isinstance(s, str) else s

def slim_item(it):
    out = {k: it[k] for k in ("display_name_localized", "name", "weapon_template", "item_type", "rarity", "item_level", "missing") if k in it}
    for key in ("perks", "traits"):
        if it.get(key):
            out[key] = [{"id": e.get("id"), "display_name": disp(e.get("id")), **({"rarity": e["rarity"]} if "rarity" in e else {}),
                         **({"value": e["value"]} if "value" in e else {})} for e in it[key]]
    if it.get("base_stats"):
        out["base_stats"] = {s["name"]: s["value"] for s in it["base_stats"]}
    return out

def pool(template):
    if not NAMES:
        sys.exit("loc_names.json missing. In-game, press Export Loadouts in the Loadout Analyzer window.")
    family = template.rsplit("_m", 1)[0] if "_m" in template else template
    out = {"blessings": {}, "perks": {}}
    for item_id, e in sorted(ID_NAMES.items()):
        if f"/traits/bespoke_{family}/" in item_id:
            out["blessings"][item_id.rsplit("/", 1)[-1]] = e.get("name")
        elif "/perks/" in item_id and e.get("item_type") == "PERK" and any(f"/{g}/" in item_id for g in ("ranged_common", "melee_common")):
            out["perks"][item_id.rsplit("/", 1)[-1]] = {"name": disp(item_id), "group": item_id.split("/")[-2]}
    print(json.dumps(out, indent=1))

def main():
    args = sys.argv[1:]
    if args and args[0] in ("-h", "--help"):
        print(__doc__)
        return
    if not PATH.exists():
        sys.exit(f"{PATH} not found. In-game, press Export Loadouts in the Loadout Analyzer window.")
    data = json.loads(PATH.read_text(encoding="utf-8"))
    if args and args[0] == "--pool":
        return pool(args[1])
    if not args or args[0] == "--list":
        for c in data["characters"]:
            print(f'{c["archetype"]:8} {c["name"]:24} lvl {c["level"]:3} presets={len(c["presets"])}')
        print("exported_at:", data["exported_at"]); return
    c = pick_character(data, args[0])
    label, talents, loadout = pick_build(c, args[1] if len(args) > 1 else None)
    out = {
        "character": c["name"], "class": c["archetype"], "level": c["level"], "exported_at": data["exported_at"],
        "which": label,
        "talents": [{k: t[k] for k in ("name", "talent", "node_type", "rank") if k in t} for t in talents],
        "loadout": {slot: slim_item(it) for slot, it in sorted(loadout.items())},
    }
    print(json.dumps(out, indent=1))

if __name__ == "__main__":
    main()
