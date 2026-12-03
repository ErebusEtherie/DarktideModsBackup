# Loadout Analyzer's Python tools

Two small scripts show your builds and drill results outside the game. They need [Python 3](https://www.python.org/downloads/) and nothing else: no game source, no extra packages and no AI tools.

Open a terminal in `mods/LoadoutAnalyzer`. On Windows, type `cmd` in the File Explorer address bar while you're in that folder. If `python` isn't found, try `py`.

## See your results: `la_stats.py`

Every drill, and every Start Recording in the F8 window, saves a `la_rec_*.jsonl` file in this folder. This script prints the same report you saw in the game, which Load History in that window also opens again.

| Command | What it does |
|---|---|
| `python la_stats.py` | Shows the newest recording |
| `python la_stats.py --list` | Lists every recording, numbered, newest first |
| `python la_stats.py 3` | Shows number 3 from that list. A file name works too. |
| `python la_stats.py --compare` | Compares the newest with the last run that had the same setup |
| `python la_stats.py 1 --compare 4` | Compares number 1 with number 4 |
| `python la_stats.py --json` | Prints the numbers as JSON, for your own scripts |

To save a report to a file, add `> report.txt` to the end of the command.

The game only compares runs from the current session. `--compare` works across sessions, and also lists what changed in the build between the two runs.

## See your builds: `la_build.py`

This reads `loadouts.json`. To create or refresh it, press F8 in the game and then **Export Loadouts**. It also updates whenever the inventory closes.

| Command | What it does |
|---|---|
| `python la_build.py --list` | Lists your characters |
| `python la_build.py zealot` | Shows the active preset |
| `python la_build.py zealot 3` | Shows preset 3, its position in the in-game list |
| `python la_build.py zealot equipped` | Shows what's on the character right now |

The class can be `psyker`, `ogryn`, `veteran`, `zealot`, `"hive scum"`, `arbites` or `skitarii`. If you have two characters of one class, add `--character <name>`.

## What the numbers mean

### Damage
- **Damage:** health actually removed from enemies. A 5,000 hit on an enemy with 100 health left counts as 100.
- **Overkill:** the part of each hit that went past the enemy's remaining health. It isn't included in Damage.
- **DPS:** Damage divided by the whole run's time.
- **DPS while hitting:** Damage divided by the time from your first hit to your last. On the Ranged and Melee tabs, it uses that kind's own first and last hits.
- **Ranged, Melee and Other Offense:** Other Offense is everything that isn't a weapon's direct damage, such as bleed, burn, Soulblaze, toxin, shock, grenades and abilities.
- **By source:** Other Offense split by what caused it. Anything without its own group shows its damage profile's name. Pushes and shouts that do no damage aren't listed.
- **By swing:** Melee split into Light, Heavy and Special. Light and heavy are the game's own label on the attack. Special is the weapon's special attacks, and swings while it's active. An activated swing that deals the same damage profile as an ordinary one counts as light or heavy, because a hit only names its profile. Other is melee that isn't a swing, such as dashes and charges.
- **By attack:** Ranged, Melee and Other Offense side by side.
- **Only enemies count:** in a drill, only the drill's own enemies count. Hits on teammates and props count as no damage.

### Crits and weakspots
- **Crits and Weakspots:** a share of hits that could have crit and did damage.
- **Crit rolls:** how many times the game rolled for a crit, how many succeeded, and how many you'd expect from the chance it used. A small gap over a few dozen rolls means little.

### Ammo
- **Ammo spent:** measured from clip plus reserve, so reloads don't hide shots. The damage each is ranged damage divided by this.

### Defense
This section appears for hostile drills and for recordings outside drills. Passive enemies don't attack, so every dodge and block would look wasted.

- **Hits taken:** attacks that landed on you. Blocked and dodged attacks and friendly fire aren't counted.
- **Incoming damage:** damage before toughness.
- **Toughness damage reduced:** how much toughness damage your talents and other modifiers removed.
- **Dodges:** dodge rolls started. Useful ones stopped at least one attack. A dodge that simply moves you away from an attack counts as wasted, unless the game also counts it as a dodge.
- **Successful dodges:** melee dodges. These are what stack Reciprocity.
- **Shots dodged:** shots that passed through you. They don't stack Reciprocity, but they do make a dodge useful.
- **Blocks:** blocks raised. Useful ones stopped at least one attack.
- **Perfect:** a block within 0.3 seconds of raising it, plus any talent bonus.
- **Broken:** the block ran out of stamina.

## Good to know

- **Live missions are less exact than drills.** Your game isn't the host there, so damage is an estimate, slightly high when a teammate hurt an enemy first. Incoming damage isn't available, and dodges can be credited to the wrong roll.
- **Unfinished recordings still work.** After a crash, the totals are rebuilt from what was saved, without ammo or toughness.
- **The labels are in English.** Names of talents, items and enemies use the language the game was in when you last pressed Export Loadouts. Wave, boost, difficulty and aura names use the game's language at the time of the run.
- **Some names can look internal,** like `chaos ogryn executor`. Press Export Loadouts to refresh the names. An item that's no longer in your exported builds also shows its internal name.
- **Your data stays here.** These scripts only read files in this folder. Those files contain your character names, so look before sharing them.

## For your own scripts

`la_stats.py --json` prints these fields:

| Field | Contents |
|---|---|
| `file`, `finished` | The recording, and whether it stopped cleanly |
| `start` | The setup and the build |
| `summary` | Every total. Each kind's fields start with `ranged_`, `melee_` or `other_`. It also holds the game's own `by_attack` and `by_breed`, the melee split `by_swing`, and `vs`, the previous run's numbers, when there was one this session. |
| `dps`, `dps_while_hitting` | As in the report |
| `by_attack`, `by_enemy` | Hits, damage and kills, by internal id. Each enemy's `armor` counts ranged and melee hits by armor type. |

A `la_rec_*.jsonl` file has one JSON object per line, and each has a `kind`: `start`, `build_state`, `crit_roll`, `shot`, `hit`, `hit_taken`, `dodge`, `dodged`, `shot_dodged`, `block_up`, `blocked`, `buff` or `summary`.

## The other scripts

`.claude/skills/darktide-loadout/` holds scripts for the Claude Code skill. You can run them yourself, and `--help` explains each one.

| Script | What it does |
|---|---|
| `analyze_rec.py` | Crit rates per weapon and chance, damage per shot, ammo per kill and buff activity |
| `extract.py` | A build as JSON. `--pool <weapon>` lists what can roll on a weapon. |
| `build_conditions.py` | What a build's effects need to be active. Needs the game source. |
| `generate_rules.py` | Rewrites a mod file after a game update. Needs the game source, and most people never need it. |
