# Ritual Danger Zones

Rings around the ritual, tripwires on the mission path, a location marker with distance, and a
completion countdown for active Heinous Ritual sites (Havoc `mutator_havoc_chaos_rituals`).
Client-side.

## How a ritual triggers (game 1.13.0 and later)

The ritual check has two halves, and either one is enough. Both use the same two numbers: 30m
starts the ritual ticking at half speed, 15m sends it to full speed.

| Half | The test | Shown by |
|---|---|---|
| Proximity | any player within 30m / 15m of the daemonhost, measured flat, within 4m of its height | the rings |
| Path | the team's furthest-ahead player past the point 30m / 15m back along the main path from it | the tripwires |

Hogtied players (respawned, waiting to be freed) count for neither. The check does not run while
the team is still in the spawn safe zone (RDZ can only see that state in solo play; the pacing manager
that holds it exists on the server only), and once a stage starts it never drops back. A running ritual
also pauses, at whatever speed it had, while any mission event runs (the passive action returns early
while the terror event manager has an active event); the status reads "paused". The
proximity half is new in 1.13.0; before it the game measured route distance only, which is why
RDZ 1.3.0 switched the rings off.

There is also a third way to set one off, and nothing can mark it in advance: **damaging a
ritualist.** If any living ritualist around the daemonhost is at 95% health or below, the ritual goes
straight to full speed, wherever the team is (`_check_damage`). A stray shot, a grenade or an area
attack that clips the circle is enough. A ritualist killed outright does not trigger it, only one left
wounded. The banner turns red (SPEEDING UP) the moment it sees a wounded ritualist, since that is
full speed by the game's rule. It cannot come before the shot that caused it, so it arrives with the
trigger or a fraction of a second after. Ritualists are easy to hit from range: in testing, two
rituals on lm_rails were set off by a shot from 55 to 65m away.

A ritual can also start with no warning at all. The game spawns each ritual's daemonhost when it
counts the team 55m of route short of it, which normally leaves 25m of walking before the 30m point.
If the game's count of the team's progress jumps (a drop, a lift, a teammate far ahead), the
daemonhost can appear with the team already past that point and start on its first tick. RDZ marks a
ritual only once its daemonhost exists. Which of the level's ritual spots the game uses is picked on the
server, though the candidate spots themselves are readable on a client (a possible later feature).

Once the fill completes, the same daemonhost wakes and hunts the team as a boss. RDZ reads its
replicated stage and drops every ritual overlay at that point (stage `waking_up`), instead of keeping them
for the whole boss fight.

## Trigger log

Each ritual writes a few lines to the game's console log (`%APPDATA%\Fatshark\Darktide\console_logs`),
all starting `RDZ ritual #N`, so a mission can be checked afterwards:

| Line | When |
|---|---|
| `seen` | the daemonhost first appears: its route distance `D` and both tripwires |
| `banner` | the banner reaches a new stage, and which input raised it (`geometry`, `fallback`, `fill` or `damage`) |
| `TRIGGER` | the game starts the ritual (its health bar appears), with what the banner showed at that instant, every player's route position, and a verdict |
| `hit` | a living ritualist first drops to 95% or below |
| `fill` | the fill speed changes between `PAUSED`, `HALF` and `FULL` |
| `over` | the health bar goes away |
| `drift` | solo play only: RDZ's count of the team's progress has been more than 3m off the server's for half a second (see below). Logged as `RDZ drift` when no ritual is waiting |

The verdict is `warned` when the banner was already amber, and `MISSED` otherwise, followed by every
cause that fits: the daemonhost not seen before the trigger (it spawned with the team already in
range), ritualist damage, a path near miss (the server counted the team a little further along than
RDZ did), a nav group edge (a player's nearest point on the route is past the wire but their nav group's
stretch of route ends a few metres short of it, and the server moves them into the next group a moment
before this client does), a proximity near miss, or `unexplained`. An on-time warning normally shows `approach` at
the trigger, with `ticking` one refresh later: the game starts the ritual at the instant the wire is
crossed, and RDZ sees the same crossing a fraction of a second after it. When the banner was only at
`approach` and RDZ's own numbers were still well short of a wire or radius, the verdict says
`warned by approach only`: the player saw amber, but RDZ had not predicted the trigger.

The `players` field on the TRIGGER line lists each player's position on the route (`off` is how far
they stand from it). A `credited` value is the progress RDZ credited that player at its last refresh,
shown when it differs by more than 0.5m from a fresh reading. With nav groups (the normal case) that
usually just means the player moved in the fraction of a second since the refresh. Only on the
nearest-point fallback (`[nearest: ...]`) does it mean RDZ refused a position too far off the route and
kept the last one it trusted. When the banner had already read ticking for 3 seconds or more before the
game's bar appeared, the verdict notes that a mission event may have held the bar back. Every line carries
the numbers behind it:
the team's route progress against each tripwire, the nearest player on the ritual's floor, and the
ritualists' health.

In solo play the game's server runs on your machine, so RDZ can read its count of the team's progress
and check its own against it on every refresh. A `drift` line says which player was ahead, how RDZ
placed them (`own` nav group, `mesh` or `snap` recovery, `last` group, a teammate's group, or the
nearest-point fallback), the group and number the server used for them, and which group each side finds
at their position. An `over` line follows when the two agree again. One refresh of difference is normal
and not logged. A TRIGGER verdict also notes when RDZ's number had been off the server's like this.

Each mission also gets one `RDZ navgroups` line: in solo play, whether RDZ's nav groups map onto the
route exactly as the server's do; in a live mission, only how many built, since there is no server copy
to compare against.

## Rings

The rings are the proximity half of the trigger. They are ground decals centred on the daemonhost at
the two radii the game tests.

| Ring | Radius | What it shows |
|---|---|---|
| Start | 30m | anyone inside it, on the daemonhost's floor, starts the ritual ticking |
| Speedup | 15m | anyone inside it, on the daemonhost's floor, sends the ritual to full speed |

"On the daemonhost's floor" is the game's rule: within 4m of the daemonhost's height, measured
flat. A player on a walkway more than 4m above or below is not counted, however close. The ring decals
paint only the daemonhost's own floor (see projection depth below), so a player on stairs or a ledge 1
to 4m up inside the radius is counted with no ring under their feet. The banner uses the full 4m window.

A ring goes once crossing it can no longer change anything, as the tripwires do: the 30m ring once the
ritual's bar is live (inside 30m can only set half speed again), both once full speed is known from a
wounded ritualist or the measured fill (full speed latches and the game stops measuring distance).

On by default. 1.3.0 switched them off because game 1.12 did not use these radii at all; the next
release switches them back on, including for installs that 1.3.0's migration had switched off.

Both are magenta at 4% opacity and they overlap inside 15m, so the inner zone is a denser magenta:
the closer you are, the deeper the color. Magenta because Darktide's palette is browns, greys and
green, and the rings need to read as something that is not part of the level. Color, opacity and
per-ring visibility are all configurable.

**Ring projection depth** (default 0.1, applies to all rings) is how far the decal projects
vertically. At 0.1 the rings stay on the daemonhost's floor: they do not climb stairs and do not bleed
onto the floor above. Raise it if you want rings visible across floors, at the cost of color on walls.

## Languages

English, German, Spanish, French, Italian, Japanese, Korean, Polish, Brazilian Portuguese, Russian,
Simplified Chinese and Traditional Chinese. Mod Options and the on-screen text follow the game's language,
which Steam sets per game: Properties, General, Language. Anything missing falls back to English.

Only the English is original. The other eleven were machine-drafted and have not been checked by native
speakers, and the game's own names for some terms could not be confirmed in every language, so wording may
not match the game exactly. Corrections are welcome on the Nexus page.

## Changelog

Versions are what went up on Nexus. Anything sitting in the repo but not on the page is under
Unreleased, so the two do not get confused.

### 1.4.2

- **No crash in Heinous Rituals missions.** 1.4.1 started reading the ritual daemonhost's stage (to clear
  everything once the daemonhost wakes) from a value only daemonhosts carry on the network, and its scan
  read it from every enemy before checking which ones were daemonhosts. The game closes when asked for a
  value a unit does not have, and a mod cannot catch that, so 1.4.1 could crash as soon as a ritual
  mission had enemies around (reported 2026-10-11). The stage is now read from daemonhosts only.

### 1.4.1

Fixes from a review of 1.4.0 against the game source, and one crash a player reported.

- **No crash at the first ritual with DMF's console log output on.** The trigger log writes a line for
  every ritual, and several carry a percent sign ("lowest 100%"). With DMF's "Output Logs to
  Developer Console" option on, DMF prints through the game's own print, which runs
  `string.format` over the line again. The percent sign then threw, DMF's report of that error carried
  it too, and the game closed (reported 2026-10-11). Logged lines now spell it out: "lowest 100 pct".
- **Markers and banners come back after your own death.** The game destroys your HUD when your corpse
  despawns and while you are hogtied, and builds a new one when you are freed; each new marker element
  starts its ids at 1. RDZ kept the old ids, so a ritual that had a banner or marker showed neither for
  the rest of that ritual, and an old id sent to the new HUD could remove an unrelated marker (a
  teammate nameplate, an objective). Every id is now forgotten on the element's init and destroy without
  a remove, adds that reached no element are retried, and the banner's stage latch lives outside the
  banner entry so it comes back at the same stage. The timer also keeps a running ritual when the game
  re-sends the encounter start on each HUD build.
- **A completed ritual drops its overlays.** The same daemonhost wakes and hunts the team once the fill
  completes, and `boss_encounter_end` only fires when the unit is removed, so the rings, the banner (red,
  "!") and any uncrossed wires stayed up for the whole boss fight. RDZ now reads the replicated `stage`
  game-object field (as the game's ambience effect does) and treats `waking_up` (5) or later as finished.
  A daemonhost whose ritualists all died also drops out at once (`HEALTH_ALIVE`) instead of after its
  4.7s death animation.
- **Marker size, the off-screen edge arrow and "Marker through walls" apply live.** All three travel in
  marker data and the template applies them to the marker's own template copy every frame; before, they
  waited for the next mission because the HUD clones the template at add time. "Marker through walls"
  off now hides a blocked marker (it did nothing before): per-marker `check_line_of_sight`, a fade on
  `raycast_result`, and a hook on `_async_raycast_result_cb` reading the hit count (BossThresholds
  0.3.0 pattern).
- **"contested" is now "paused".** The game never pushes a ritual back: its timers only grow, and with
  no ritualist chanting it kills the daemonhost rather than stalling. The one stall is the pause while a
  mission event runs, after which the ritual resumes at the same speed.
- **Full speed from the measured fill.** Full speed fills 9x faster per chanting ritualist than half
  speed (the trigger log's FULL classifier), so a sustained rate above 0.12 %/s per living ritualist,
  held 1.5 seconds, turns the banner red. Only once all eight ritualists are known, so a missed one
  cannot inflate the rate. Catches a ritualist wounded and killed between refreshes and the server
  crediting the team past the close wire first.
- **"Show timer" governs the banner too,** and near-complete turns the banner red. The marker that used
  to carry both stands down while the banner is up, so before this the setting did nothing visible and
  the near-complete colour never showed.
- **Site rings follow the ritual** (see Rings).
- **Only ritual missions do the work.** The nav-group build, progress tracking, the trigger log and the
  full enemy scan used to run in every mission, Expeditions included. A client can tell from mission
  start whether rituals are possible (the rituals circumstance loads `mutator_monster_spawner` on every
  machine; `Detection.is_ritual_active` looked it up by the wrong name and nothing called it). A
  daemonhost in the witch-tag list switches everything on anyway.
- **No per-frame wrapper on `HudElementWorldMarkers.update`.** It re-injected the templates and
  allocated a table every frame in every mission and the hub; a profiler charges such a wrapper the cost
  of every marker the game draws. Injection happens in `_template_by_type`, at add time.
- The "Enabled" checkbox is gone: nothing read it. The switch in the DMF mod list is the real one.
- The trigger log notes when a ritual's bar may have been held back by a mission event (see Trigger log).
- README corrections: the rings and the 4m window, `credited`, the spawn safe zone (solo play only), and
  that candidate ritual sites are readable on a client.

### 1.4.0

Built for game 1.13.0, which rewrote the ritual trigger
(`BtChaosMutatorDaemonhostPassiveAction._get_closest_player`).

- **Twelve languages.** Mod Options, the warning banner and the marker follow the game's language (see
  Languages). The banner headings and the marker's "contested" were English-only text in the code and now
  come from the localization file. The eleven translations are machine-drafted.
- **No engine main path query while no path is registered.** An expedition unregisters the main path at
  every location change while gameplay carries on (`ExpeditionSpawner` `despawning_levels`, then
  `MainPathManager.reset` and `destroy`, then `EngineOptimized.unregister_main_path`), and an engine
  query in that window (`closest_position`, `closest_position_between_nodes`, `position_from_distance`)
  dereferences a null path: an access violation, which no Lua error handler catches. Found by
  BossThresholds 0.3.2 from an exp_wastes crash log. Progress tracking already checked, once per refresh;
  the tripwire drawing, the trigger log's player rows, the drift line and `rdz_path` did not. Every
  projection now asks `is_main_path_registered` first, `navgroups.lua` is resynced to BossThresholds
  0.3.2, and the `MainPathManager.destroy` hook drops everything taken from the old path, not only the
  nav groups. The harness replays the location change with stubs that record a crash.
- **Rituals now also trigger by proximity**, matching the game: any player within 30m of the
  daemonhost, measured flat and within 4m of its height, starts the ritual ticking, and within 15m
  sends it to full speed. Either this or the path check is enough. `PathModel.proximity` reproduces
  the game's loop over `valid_enemy_player_units`, and the warning combines both halves.
- **The ritual's place on the route is measured the new way.** The game now computes it once, when the
  daemonhost enters its passive action: snap onto the nav mesh, then
  `MainPathQueries.closest_travel_distance_vertical_aware(main_path_segments, pos, 4)`, falling back
  to the plain nearest point. That function is plain Lua in the game's own module, so
  `PathModel.ritual_distance` calls it directly instead of copying it. On a multi-level map the old
  3D nearest point could snap to a stretch of route on another floor and put both tripwires there.
- **Tripwires are plain subtraction**, `D - 30` and `D - 15`. The game dropped the round trip through
  `position_from_distance` and back that 1.3.0 copied.
- **Hogtied players no longer count** as the team's furthest-ahead player, nor for proximity. The
  game builds both of its player lists with `valid = not PlayerUnitStatus.is_hogtied(...)`. Same bug
  and fix as Respawn Rewind 1.4.2: a teammate who has just respawned lies hogtied at their beacon,
  often ahead of the team, and could trip a wire the game does not consider tripped.
- **The rings are back on by default**, since they now picture half of the real rule. A v3 to v4
  settings migration turns them back on for installs that 1.3.0's migration switched off, and leaves
  installs from before 1.3.0 alone, since those were never switched off by a migration.
- **The perception and untargetable gates are NOT applied.** The game takes both bails, and
  `Detection.perception_disabled` / `Detection.is_untargetable` exist and `rdz_path` reports them, but
  neither read has been confirmed on a client, and a wrong gate fails in the dangerous direction by
  silencing a real warning. The 1.3.1-test build applied them; this does not.
- `rdz_path` now reports the proximity distance and verdict, and the ritual's route distance by the
  new method beside the old 3D one (`old3d`), so a map where the two disagree is easy to spot.
- **A trigger log** (see above) records, for every ritual, the moment the game started it against what
  the banner showed at that moment, plus ritualist hits and the fill speed. Written after a test run
  where the banner sometimes went amber only after the ritual had started, with no way to tell from
  the log why. Its lines go through `mod:info("%s", line)`: in 1.4.0-test2 they went in as the format
  string, and DMF dropped every line containing a percent sign.
- **A wounded ritualist turns the banner red straight away.** It is the game's own rule
  (`_check_damage`: any living ritualist at 95% health or below means full speed). Before this, the
  banner only noticed the fill moving and showed amber TICKING for a ritual already at full speed.
- **Team progress is measured the server's way.** The server credits each player through the nav group
  they stand in, projected onto the stretch of route that group owns. RDZ now rebuilds those groups on
  the client (`navgroups.lua`, copied from BossThresholds, which took it from Respawn Rewind's nav-groups
  branch) and credits players the same way. Checked against the server's own number in a SoloPlay run:
  47 of 50 line crossings within 0.5m, against 28 of 50 for the old nearest-point method. This ends the
  late warnings where a player stood more than 20m off the route (the old rule held them back while the
  server counted them) and the false jumps where the route folds back on itself. If the groups cannot be
  built, RDZ falls back to the old method, and the trigger log says so (`[nearest: reason]`).
- In solo play the trigger log also prints the server's own progress (`server=`), and a missed trigger
  says whether the server's path half fired.
- In solo play the trigger log also checks RDZ's progress against the server's on every refresh for the
  whole mission, not just at the trigger (`drift` lines), and checks once per mission that RDZ's nav
  groups match the server's (`RDZ navgroups`). Written after a cm_archives run where RDZ's number stayed at 107.0 for 4.7 seconds
  while the server's walked on to 127.6. The ritual was still warned, but only because the banner had gone
  amber just before RDZ's number stopped.
- **The nav groups are freed before the game destroys its nav world,** in a hook on
  `MainPathManager.destroy`, the moment the game frees its own. Freeing them on the next update, as the
  earlier test builds did, came after the nav world was gone, which risks a crash no Lua error handler
  can catch. Mission-end teardown steps also run independently now, nav groups first, so one that fails
  cannot carry them into the next mission. Both taken from BossThresholds 0.1.0, whose `navgroups.lua`
  this copy matches apart from the names and two read accessors.
- A trigger at a nav group edge is named as one instead of `unexplained`. Seen in a live core_research
  mission: all four players read 756.9 against a wire at 766.1 while three of them stood past it, and RDZ
  jumped to 766.6 a tenth of a second after the game started the ritual.
- Diagnostics carried over from the unreleased 1.3.1 work: an `rdz_perf` command that times the
  update loop a phase at a time, `scan_sizes` for the enemy scan, and a nav-mesh snap probe behind
  `rdz_path`.

### 1.3.0

- Rituals trigger on main-path distance, not on how close you are to the daemonhost. The game projects
  the daemonhost onto the mission's main path, marks two points 30 m and 15 m back along it, and
  compares them against whichever player has pushed furthest. Crossing the first starts the ritual
  ticking, crossing the second sends it to full speed, and neither un-triggers. Those two points are
  now drawn on the path as tripwire rings.
- The on-screen warning runs off that same check instead of the local player's distance, so it fires
  when a teammate ahead trips the line. A new approach stage appears before the first point. Stages
  latch, matching the game.
- The warning and the marker no longer stack: while the warning is up it carries the distance and
  countdown itself, so a ritual draws one icon instead of two.
- The rings around the ritual site are off by default (carried to existing installs by a settings
  migration). They described a trigger radius the game does not use. Still available as a locator.
- The icon used by the marker and the warning is selectable: the plain skull, or the game's own Heinous
  Rituals circumstance icon. The skull stays the default, because the ritual icon is a busier shape
  that takes up more of the screen.
- Fixed an untriggered ritual showing the near-complete marker: the countdown reads the daemonhost's
  health as the ritual bar, and an untriggered daemonhost is at full health. This also un-broke the
  observed-progress check, which had been baselining from that full-health reading.
- Fixed warning while the team is still in the spawn safe zone, which the game does not allow. (Solo
  play only, it later turned out: the spawn-area state lives in the server's pacing manager.)
- Fixed team progress being taken from the nearest path point to each player, which read as forward
  progress on maps that lock you in a room for an objective.

### 1.2.0

- Fixed the packaged ZIP storing Windows backslash path separators, which broke extraction on
  Linux and Proton.
- Throttled the detection and ring re-styling. This sharply cuts the mod's CPU cost. It was the
  heaviest mod in a typical load order (measured at over 2 ms/frame during an active ritual) and
  now holds Lua memory steady.
- Added a two-stage on-screen warning as you approach a ritual: an amber alert at 30 m and a red
  escalation at 15 m, with an off-screen direction arrow. Configurable size and text color, and it
  can be toggled, in the mod options.

### 1.1.0

- Removed the 55m trigger ring. It drew a 110m disc that smeared across every wall it touched, and it
  was already off by default.
- Ring defaults that were tested rather than guessed: magenta at 4% opacity, with a projection depth of
  0.1 so a ring stays on the daemonhost's floor instead of climbing stairs and bleeding onto the floor
  above. Dashed rings were built first and abandoned: tiling a circle out of small decals costs far
  more than one decal and looks worse than the thing it was meant to fix.
- Existing 1.0.0 installs are migrated onto the new defaults instead of being left on the old ones.

### 1.0.0

- First release. Finds active Heinous Ritual sites, rings them on the ground, marks the site with a
  location marker carrying the distance, and counts down to completion with a status word for filling,
  contested and near-complete. A ritual off the edge of the screen gets a direction arrow.

## Credits
- Detection logic ported from **RitualZones** (Nexus 687) by **LAUR3HTE**, used with permission per its Nexus terms.
- Decal ring technique learned from **Danger Zone** (Nexus 440) by **LeicaSimile**. Uses the base-game decal via public engine APIs. No Danger Zone assets or code are included.
