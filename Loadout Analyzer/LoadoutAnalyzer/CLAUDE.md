# LoadoutAnalyzer

A Darktide mod for testing builds. This folder also holds a Claude Code skill that reads your saved builds and gameplay recordings. Start Claude Code in this folder (`mods/LoadoutAnalyzer`), because the skill and its commands are found from here.

## What the skill needs

- **Python 3**, to run the skill's scripts.
- **Your builds:** press F8 in the game and then Export Loadouts. This writes `loadouts.json` and `loc_names.json` here. Builds are also exported whenever the inventory closes.
- **Recordings, to review how a build played:** use Start Recording in the F8 window, or run a drill. Each one writes a `la_rec_*.jsonl` file here.
- **The game source, for what talents and blessings actually do:** clone https://github.com/Aussiemon/Darktide-Source-Code. Keep it as `Darktide-Source-Code` inside this folder or next to it, or point `DARKTIDE_SOURCE` at it. To set that for this folder only, create `.claude/settings.local.json`:

  ```json
  { "env": { "DARKTIDE_SOURCE": "<the folder you cloned it to>" } }
  ```

The source is read-only and can lag the live game.

## Without Claude

`la_stats.py` prints a recording's report as the game shows it, and `la_build.py` prints a readable build. Neither needs the game source. `TOOLS.md` has their commands and explains each number, so point the user there, or run them to see what the user saw.

## Using it

Ask Claude in plain language, or type `/darktide-loadout`. For example:

- "Check my Psyker build slot 1 for crits."
- "What does my equipped Zealot build need in order to be active?"
- "Review my latest recording. What should I replace?"

A slot number is the preset's position in the in-game list. With no slot, the active preset is used. `equipped` means what's on the character right now.

The skill's instructions are in `.claude/skills/darktide-loadout/SKILL.md`. `docs/` holds its notes on damage, armor, crits, difficulty and class names, and `docs/weapon_blessings/` lists every weapon blessing with its tier 1 to 4 values and mechanics (start at `index.md`).

## Rules for Claude

- Use the game's display names for talents, blessings and perks, not internal ids.
- Cite the source file for each mechanic, and say when something is inference.
- Check `exported_at` before trusting `loadouts.json`. If it's stale or missing, ask the user to press Export Loadouts.
- Internal class names: `broker` is Hive Scum, `adamant` is Arbites, `cryptic` is Skitarii. The rest are in `docs/class_names.md`.
- After a game update, update the source checkout and run `python -I .claude/skills/darktide-loadout/generate_rules.py`. It rewrites the mod's `LoadoutAnalyzer_rules.lua`.

## If something goes wrong

`la_debug.log` in this folder records each session's events and errors. Read it first. It starts fresh each time the game launches, so copy it right after a problem. `loadouts.json`, `la_rec_*.jsonl` and `la_debug.log` hold the user's own play data, so check with them before sharing any of it.
