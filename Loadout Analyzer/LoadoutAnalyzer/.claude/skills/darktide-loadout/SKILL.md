---
name: darktide-loadout
description: Analyze a Darktide character's saved build (talents, weapons, curios) from the mod's loadouts.json dump, and review gameplay recordings (la_rec_*.jsonl logs) to see how the build actually performed. Use when the user asks about a class build by preset slot number, e.g. "check my Psyker build slot 1 for crits", or hands over a recording.
---

# Darktide loadout analysis

Request format: `<class> build slot <N>: <question>`. If no slot is given, use the active preset; `equipped` means what is on the character right now.

## 1. Load the build

```
python -I .claude/skills/darktide-loadout/extract.py <class> <N|equipped>
python -I .claude/skills/darktide-loadout/extract.py --list      # what exists + export time
```

The data comes from `loadouts.json` in the mod folder, written by the window's Export Loadouts button and automatically whenever the inventory closes. If the file is missing, or the user says they just changed the build, tell them to press Export Loadouts in the mod window (F8) (check `exported_at` before trusting it). Class names: see `docs/class_names.md`. The slot number is the preset's position in the in-game preset list.

Output: talents (`talent` internal id, `name` display name, `node_type`), and weapons/curios under `slot_primary` (melee), `slot_secondary` (ranged), `slot_attachment_1..3` (curios), with perk/blessing ids, rarity (tier), and base stat values.

Display names: the user does not know internal ids. Every perk, blessing and talent you mention must use its in-game name (`display_name` / `name` fields; they come from `loc_names.json`, which the same button writes). `extract.py --pool <weapon_template>` lists every blessing and perk a weapon can roll, by display name, for "replace X with Y" suggestions. If a display name is null or `loc_names.json` is missing, ask the user to press Export Loadouts rather than showing internal ids. Always phrase swaps as "replace <current display name> with <replacement display name>". Talents are likewise by display name, and only suggest swapping to talents that exist in the class's tree (`ui/views/talent_builder_view/layouts/<class>_tree.lua`).

## 2. Resolve what the ids mean — from source, don't guess

The game source is a checkout of https://github.com/Aussiemon/Darktide-Source-Code, and it's read-only. `DARKTIDE_SOURCE` names its folder. Without that variable the scripts look for `Darktide-Source-Code` inside the mod folder and next to it. If it's missing, tell the user to clone it and set the variable. The paths below are under its `scripts` folder. It can lag the live game.

Read `docs/` first for anything it covers:
- `docs/damage_and_armor.md`: the damage calculation, armor, rending, finesse
- `docs/critical_strikes.md`: crit chance, how rolls work, Lucky Bullet, Surgical
- `docs/enemy_armor_types.md`: armor per enemy and body zone
- `docs/difficulty_and_modifiers_research.md`: difficulty and Havoc
- `docs/class_names.md`: internal class names
- `docs/weapon_blessings/index.md`: every weapon blessing by weapon family, with its in-game name and description, the value of each tier (1 base to 4 max) and what its buffs do. Open the family's page, not the whole folder. `generate_blessing_doc.py` rebuilds it after a game update.


- **Talent effects:** `settings/ability/archetype_talents/talents/<class>_talents.lua` (grep the internal `talent` id), then the buff templates it references under `settings/buff/archetype_buff_templates/`.
- **Weapon blessings (`traits`):** `settings/equipment/weapon_traits/weapon_traits_bespoke_<template>.lua`, buff templates in `settings/buff/weapon_traits_buff_templates/`.
- **Weapon perks:** `settings/equipment/weapon_traits/weapon_perks_{melee,ranged}.lua`.
- **Curio perks/blessings:** `settings/equipment/gadget_traits/`.
- **Weapon behaviour:** `settings/equipment/weapon_templates/` (crit chance, damage profiles, etc.); `base_stats` values are 0–1 sliders over the template's stat ranges.
- Blessing/perk `rarity` is the tier (1–4 → I–IV); curio `value` is the rolled magnitude.

## 2b. What a build needs in order to be active

```
python -I .claude/skills/darktide-loadout/build_conditions.py <class> <N|active> [--all] [--why]
```

Classifies each talent, blessing and perk as ALWAYS, WHILE, STATE, STACKS, EVENT or ALLIES by reading the buff templates in the game source. It reads text, so check the named template before relying on a result (`--why` names it). Curio traits currently show UNRESOLVED.

After a game update, update the source checkout and run `python -I .claude/skills/darktide-loadout/generate_rules.py`, which rewrites the mod's `LoadoutAnalyzer_rules.lua`.

## 3. Answer the request

State the build you analyzed (class, slot, export time) first. Quote the specific talents/blessings/perks that matter and cite the source file for each mechanic you claim. Separate what the source confirms from inference; if a mechanic isn't in the source you read, say so. Total crit chance, for example, is the sum of the class's base, the weapon's modifier, talents, blessings, perks and curios; show each term (`docs/critical_strikes.md`).

## 4. Feedback loop: reviewing a recording

The user records a session with Start/Stop Recording in the mod window (F8), or runs a drill. It writes `la_rec_<time>_<class>.jsonl` in the mod folder, one flushed JSON line per event (`start` build snapshot, `crit_roll`, `shot`, `hit`, `dodge`, `dodged`, `shot_dodged`, `block_up`, `blocked`, `buff`, `summary`). Drill recordings carry `drill`, `boost` and `drill_challenge` in `start`, and count only the drill's own enemies. Recorder source: `scripts/mods/LoadoutAnalyzer/LoadoutAnalyzer_recorder.lua`.

`python -I la_stats.py` prints the report as the game shows it, with display names, and `--compare` sets two runs side by side. `python -I la_build.py <class> <N>` prints a readable build. Use them to see what the user saw, and `analyze_rec.py` to dig deeper. `TOOLS.md` explains each number.

```
python -I .claude/skills/darktide-loadout/analyze_rec.py [path]    # default: newest recording
```

It prints crit rate actual vs expected (per weapon and per chance bucket, with a z-score), damage per hit/shot, kills and ammo per kill by breed, and buff procs/uptime. Then:

1. Say which build was recorded (the `start` snapshot: preset slot, talents, blessings/perks) and compare it with the current `extract.py` output; if they differ, the log is for a different build.
2. **Succeeding / failing**: judge from the numbers, not the theory. A crit rate within about |z| < 2 of expected means the engine matches the model; a persistent gap points at something the model misses (name the likely cause only if the source supports it, otherwise say it is unexplained). Buffs with low uptime or few procs are the build's weak links; buffs that stack to max often are working.
3. Caveats to state: `shots_since_kill`/`ammo_since_kill` are measured since the previous kill of any breed, so they are rough in mixed fights; small samples (a few dozen rolls) cannot confirm a crit rate; crit rolls use a pseudo-random distribution, so the z-score is conservative (`docs/critical_strikes.md`).
4. End with concrete "replace <display name> with <display name>" changes, using section 1's rules, and say which log numbers motivate each one.
