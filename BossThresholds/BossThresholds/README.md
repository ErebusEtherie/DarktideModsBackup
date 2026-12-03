# Boss Thresholds

Marks the points on the route where a boss, a boss patrol or the Havoc Twins can be triggered, with the live
chance on the next one in each section. In missions with captains, each monster line also carries the chance
of a captain. Design and test evidence: `specs/2026-10-03-boss-thresholds-design.md` (0.1.0 and 0.2.0) and
`specs/2026-10-06-boss-thresholds-captains-twins-design.md` (0.3.0).

## What you see

Every boss spawn point has a trigger line on the route: a monster spawns when the team's furthest player
reaches 40m before the point, a boss patrol at 60m before it. The server picks which points are live at
random and never tells clients, but it puts at most one monster or patrol in each section of the map, and
on three-section maps at Heresy, Damnation and Havoc rank 11 and up exactly one (Havoc ranks 1 to 10 roll
fewer bosses, so a section can be empty there). So the odds can be shown honestly, and they sharpen as you
go.

- **Bars across the route** mark the lines within the draw distance ahead (150m by default): red for a
  monster line, orange for a patrol line, purple for a daemonhost line (off by default), teal for a Twins
  line.
- **The nearest line ahead of each kind** is drawn at full strength: the nearest monster or patrol line,
  and the nearest daemonhost and Twins line when those layers are on. Other lines ahead are drawn at half.
- **A label** on the next line of each section gives its chance, in the line's color: "Patrol 17%",
  "Monster certain". A layer you switch off never takes the label from another: with patrol lines off,
  the next monster line is labelled.
- **As you pass a line and nothing comes**, it dims (pending), and the lines left in that section share
  its chance once the team is 25m past it and 5 seconds have gone by with spawning on. The last line of a
  section that must hold a boss reads certain.
- **When a boss or patrol spawns**, every line in its section disappears at once, except a line a captain
  can still come from (see Captains and the Twins).
- **The chances read every section together** (since 0.4.0). The game rolls a mission's bosses all at once
  and then spreads them over the sections, so what one section shows changes the others. At Damnation on a
  three-section map the roll is one monster and two patrols or the reverse: once a monster comes in the
  first section, each other section holds a patrol at 2 in 3. A section found empty can make every other
  one certain to hold something.
- **While the game has stopped spawning bosses**, passed lines stay dimmed instead of disappearing, and
  keep their label with "(held)" after it: "Monster certain (held)". The game holds a boss whose line was
  passed and spawns it, at its own point, as soon as spawning is back on. Solo, the mod reads the game's
  own switch. In a live game it holds while about 140 or more enemies are on the map (the game stops at
  145) and while an event or the finale is running, since a level can switch boss spawning off for its
  events and a live game does not show it. An event alone is a weaker sign, so then only a line that
  reads certain is labelled "(held)".
- **Labels through walls** is an option, on by default. Turn it off to hide a label while a wall is between
  you and it. Bars are drawn on the floor, so walls already hide them. Labels are invisible while Mod
  Options is open, so check the change with the menu closed.

A line you have passed never comes back, even if the furthest player dies.

Nothing is drawn in the Mourningstar, the Psykhanium, or on expeditions (those spawn bosses on a timer,
not on lines).

## Captains and the Twins

High Havoc ranks add extra captains and the Twins, two captains that spawn together at one spot on the
route. The "more captains" mission condition adds captains on any difficulty. The mod reads the modifiers
the mission carries, so none of this appears in a mission without them.

- **The Twins** have a layer of their own, on by default, in teal. There is one bar for each spot the Twins
  can spawn at, 55m before the spot along the route. The label on the next Twins line gives its chance:
  "Twins 20%". Pass a Twins line with nothing coming and the chance moves to the lines left, up to "Twins
  certain" on the last one. When the Twins spawn, every Twins line disappears. Nothing in the game holds the
  Twins back, so their passed lines are never held dimmed.
- **Captains** spawn at the monster spawn points, on the same lines. Where a mission has them, the monster
  label gains a captain chance: "Monster 25% / Captain 30%". The captain part is left out when it would
  read 0%. The game rolls one gap for the mission and places each captain at least that far after the one
  before, and the chance is worked out from that rule.
- **A monster line stays drawn while a captain can still come from it**, even after its section's monster
  or patrol has appeared. It then reads "Captain 22%" in the monster color. After a captain appears, the
  lines inside the gap drop to 0% and disappear, unless a monster can still come from them. When the game
  holds a captain back during an event, its line stays drawn, labelled "(held)", until the captain arrives.
- **Captain chances** is an option in the layers group, on by default. Off, labels show the monster chance
  only and every line clears with its section as before. It does nothing while the monster layer is off.
- **When the chances cannot be given** (the mission carries two captain conditions at once, or the
  calculation gave up), the mod says so once in chat, and labels show no captain part. A captain can still
  come on any monster line.

## Settings

Layers (monster, patrol, daemonhost, Twins), captain chances on monster labels, chance labels on the next
line of each section or on every drawn line, labels through walls (on by default), draw distance, bar
length, bar projection depth (raise it if bars vanish on stairs or debris), a color and bar opacity per
layer (the opacity applies to bars), label opacity (100 by default; lower it if labels cover enemies you are
tracking), and the debug log for bug reports.

## Languages

English, French, German, Italian, Japanese, Korean, Polish, Portuguese (Brazil), Russian, Spanish, Simplified Chinese and Traditional Chinese. Simplified Chinese is by EasyRain233; the
others are machine translations, and corrections are welcome. Mod Options and the labels follow the
game's language, which Steam sets per game: Properties, General, Language.

## Install

Requires the Darktide Mod Loader and the Darktide Mod Framework. Install through Vortex or by hand like any
other DMF mod. It is client-side: it reads what your game already knows and changes only what you see,
in solo play and in live missions alike.

## Good to know

- Works on every difficulty, Havoc included. The bars and chances cover the bosses, patrols, captains and
  Twins the game triggers from these lines. Bosses that arrive another way (the Twins mission, Havoc's
  other extra monsters, and bosses a mission's own events spawn) get no bar and never change a chance.
- Twins that the game swaps in for a monster spawn at that monster's own point. Its line already marks the
  place, and its label still says "Monster". When the twin appears, its section clears like any boss's.
- Some mission conditions change the rolls, and the mod reads them:
  - A condition that removes a kind (no patrols in Endless Hordes, no daemonhosts in Heinous Rituals)
    leaves that kind's lines undrawn and gives the other kind the right odds.
  - A condition that raises the difficulty (Hi-Intensity) uses the raised difficulty's odds.
  - A condition that lays bosses, patrols or daemonhosts at intervals along the whole route (some
    Maelstrom missions, More Monsters, and the daemonhosts of many live events and power cut missions)
    replaces the normal roll for that kind with a chain: one gap drawn for the mission, and a pick at
    least that far past the one before, as many to a section as fit. The mod works out each of those
    lines' chance from that rule, the way it does for captains (since 0.4.0; 0.3.3 hid them), and a spawn
    of that kind clears no section, since the chain can put another there. The other kind keeps its
    section odds. If those chances cannot be given (the condition's gap cannot be read, or what was seen
    fits no chain), the mod says so once in chat and does not draw that kind.
- In a live game the mod cannot see when the game stops spawning bosses, so it holds passed lines on the
  two signs that go with it (a crowd near the game's limit, or an event running). A passed bar can stay
  dimmed for a while after the danger is over. Solo, it reads the game's own switch.
- A boss whose line was passed while spawning was stopped appears at its own point the moment spawning
  restarts, which can be behind you. Its line stays dimmed until then, and the section clears when it
  appears.
- If bars are missing on stairs, grating or debris, raise the bar projection depth in Mod Options.
- Joining a mission in progress, or reconnecting to one: the mod did not see what spawned before you
  arrived. Lines the team had already passed are left out, and the lines after them keep their starting
  chance instead of climbing, so a section whose boss already came never reads certain.
- Switching the mod off mid-mission hides the drawing. Lines the team passes while it is off are treated
  the same way as a late join when you switch back on. A mission started with the mod off draws normally
  once you switch it on.

## Debug log

Off by default. To report a problem, switch it on in Mod Options, play the mission to the end, and send
the console log from `%APPDATA%\Fatshark\Darktide\console_logs\`. Every line starts `BT `. Errors
(`BT hook_error`) are written even with the debug log off, once per mission each. A percentage is
written `pct` (`prior=33pct`): with DMF's "Output Logs to Developer Console" option on, log lines go
through the game's own formatter, and a `%` sign in one closes the game.

| Line | Meaning |
|---|---|
| `BT mission` / `BT tier` | Mission, difficulty (`challenge_used` when a condition moved it), pacing template, the counts the server rolls (after any override), section counts |
| `BT late_start` | Lines the team passed unseen were set aside: `reason` join (joined in progress) or mod_off, the team's `ahead`, and how many `lines` |
| `BT spawners_read` | Spawn points the mod read from the level because it was off while the level loaded: `hooked` seen as they loaded, `added` read now |
| `BT fill` / `BT fill_chain` / `BT fill_odds` | A condition lays this `pool` along the whole route (`mutator`, `gap`); its chain model built, and rerun when a spawn of that kind was seen (`K`) or a point ruled out (`R`). `BT fill_owed` is a point held back during a pause, `BT fill_model_broken` that the calculation gave up, `BT fill_off` that the chat notice went out and that kind is not drawn |
| `BT joint_fallback` | No roll the game could make fits what was seen (a spawn the rules cannot explain), so each section is read on its own for the rest of the mission |
| `BT captains_off` | The mission has captain conditions (`modifiers`) but no captain chances can be given; the chat notice went out |
| `BT cand` | One per spawn point: id, section, `D`, `line_m` (D - 40), `line_p` (D - 60), `on_mesh` |
| `BT board` | The odds were built: `lines`, sections per pool, points skipped as `off_mesh`, any section `lost_sections` with them, and the kinds a condition `filled` |
| `BT mutators` | The modifiers the mission carries: `twins` (with its `trigger` distance), `captains` (with its `gap` range), any count override (`monsters_override`, `witches_override`, `patrols_override`), `single_twin`, and `challenge_by` for a condition that moves the difficulty. `BT twins_unsupported` means a Twins modifier this mod cannot place, `BT captains_ambiguous` means more than one captain modifier (no captain chances) |
| `BT twins` / `BT twins_spot` | The Twins spots: how many were kept and dropped (`no_distance` when a spot had no route distance on this machine), then one line per spot with its `section`, `line` and `prior` |
| `BT captains` / `BT captain_odds` | The captain model built (`points`, `gap`, `step`, `ms`), and rerun when a captain was seen (`K`) or a point ruled out (`R`). `BT captain_owed` is a captain the game held back during an event, kept owed instead of ruled out. `BT captain_model_broken` means the calculation gave up and captain chances are off |
| `BT truth_pick` | Solo only. What the server rolled, matched to a candidate (`delta` in meters). `fill=yes` marks a pick a condition's chain laid |
| `BT cross` | A line reached by this mod's progress (`ahead`), with `raw` and the server's own number when solo |
| `BT rule_out` | A crossed line ruled out: 25m past it, and 5s with spawning on since it was crossed |
| `BT board_hold` | Monster spawning went off (`paused=yes`, with `source` gate, crowded or event), its reason changed, or it came back on; `pending` lines are held meanwhile |
| `BT resolve` | A section resolved by a matched spawn |
| `BT spawn` / `BT patrol` | A monster, captain (`kind`) or patrol appeared, its candidate, distance, `listed`, `from_point`. A twin on a monster point is logged here as a monster |
| `BT twins_spawn` / `BT twins_unmatched` | The Twins appeared: the spot they matched and the distance, or `unmatched` when no spot was within 3m |
| `BT truth_spawn` | Solo only. The server spawned something, with its progress next to this mod's |
| `BT truth_twins` / `BT truth_captain` | Solo only. The server's Twins location matched to the nearest spot (`dist`, meters between them: a large one means this mod dropped the server's spot), and each captain its fill placed matched to a candidate (`delta` in meters) |
| `BT navgroups` | Once per mission: whether the server's nav groups were rebuilt on this machine (`built`, `groups`, `ms`, `layers`), or the `reason` they were not |
| `BT progress_diag` / `BT progress_track` | How the progress model read each player at mission start. `on_route` counts players whose nearest-point sample that tick was within 20m of the route, `exact` those projected the server's way through a nav group |
| `BT proj_split` / `BT proj_join` | A player's nearest-point projection (`old`) moved more than 15m from the server's way (`exact`), or came back within 5m. At most 40 a mission |
| `BT pacing` | Solo only. Monster spawning switched off or on, with the server's `reason` and the two client signals at that moment |
| `BT draw` | The draw's health changed: `status` (ok, no_package, no_world), rows asked for, `decals` spawned, `styled` fully, the first `failed` material call, `labels` asked for and `confirmed` by the HUD |
| `BT signal` | An event objective started or ended (`event_type`), or the enemy count crossed 140 up or 130 down (`crowded`) |
| `BT summary` | Per section at mission end, plus a Twins line (`truth` and `truth_dist` when solo), a captains line (`model=active` or `model=broken`) and a `type=fill` line per filled kind when the mission has them |
| `BT hook_error` | Something in the mod failed. Always logged, even with the debug log off |
