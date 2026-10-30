# Respawn Rewind

A client-side Darktide (DMF) mod. While a teammate is dead or awaiting respawn, it marks where they
will respawn and the point on the path to stay behind to pull that respawn to a closer beacon. Purely
local and client-reliable: it reads only client-available data (respawn beacon units, the main path,
player state), so it works in a live mission. Darktide runs missions on dedicated servers, so
every player is a client and nobody is the server except in solo play.

## What it shows (only while a teammate is dead and waiting to respawn)

Knocked-down teammates need a revive, not a respawn, so nothing is shown for them.

- **Respawn marker** (light blue): the beacon where a dead teammate will respawn, with distance. It is
  computed from the game's own selection rule (the nearest beacon far enough ahead of the
  furthest-ahead living player), so it is correct in a live mission, not only under solo play.
- **Run back** (green): the main-path point the living players should fall back behind to pull the
  respawn to the nearest earlier beacon. When the active beacon is already the earliest one, it is not
  shown (there is nothing earlier to pull to).
- **Stay behind** (green): the active beacon's own line, with the room left before it. Push past it and
  the respawn moves on to the next beacon, further away. Not shown for the last beacon on the map, where
  pushing on changes nothing. "Show run-back point" covers both lines.
- **While you are dead and spectating, or hogtied**, the markers stay up, seen from the player you are
  watching. The game replaces your HUD with a spectator HUD that has no world markers at all; the mod
  gives that HUD a marker element that takes only its own markers, so pings and objectives stay hidden
  while you spectate, as before. "Show markers while you are dead and spectating" turns this off.
- **Chat announcement** (off by default): when a teammate dies and a short fall-back would move their
  respawn much closer, one message to the mission chat, worded for players without the mod. For example:
  "[Respawn Rewind] Bob will respawn 60m ahead of the front player. Front player: fall back 7m and the
  respawn moves 70m closer." Sent only when the fall-back is 40m or less and the respawn moves at least
  25m closer, once per death. Each copy of the mod waits a random 0.5 to 2.5 seconds and stays quiet if
  another player's Respawn Rewind has already announced it. In solo play there is no mission chat, so
  the message is shown only to you, marked as not sent.

## Settings (F4 mod menu)

Show respawn marker, Show run-back point, Show markers while you are dead and spectating, Announce a
closer respawn in chat, Safety margin, Map practice (show the layout, the points, the lines, the
numbering), Marker size, Markers through walls, Show distance on markers, Marker icon. The mod itself is
switched on and off from the DMF mod list.

## How it works

Dead players respawn at a beacon the game picks by main-path distance: the nearest beacon at least 25m
of path distance ahead of the furthest-ahead living player. The mod reads the beacon units and the main
path on the client and applies the same rule, so its marker matches what the game will do. Holding the
party back lowers that furthest-ahead distance, which can pull the respawn to an earlier beacon; the
hold-back marker is the line to stay behind for that.

Details of the game's rule that are easy to miss, all confirmed against `respawn_beacon_system.lua`:

- **The beacon is held while anyone is hogtied.** `fixed_update` reads
  `self._priority_respawn_beacon or self._current_active_respawn_beacon` and only calls
  `_find_optimal_beacon` when both are nil, and `_update_hogtied_players` clears the held beacon as soon
  as nobody is hogtied. So in an ordinary death the game re-picks every tick from the live ahead-distance
  (which is what makes falling back work), and after a respawn it keeps sending new deaths to the beacon
  the hogtied teammate lies at.
- **The hold moves forward.** On a linear path, once the rearmost free player is more than 30m past a
  hogtied teammate (`PLAYER_MOVE_PLAYERS_TO_BEACON_DISTANCE`), the game re-picks a beacon, teleports the
  hogtied players onto it and holds that one. The mod reads the held beacon from where the hogtied
  players stand, so it follows the move.
- **There are two rules, chosen by path type.** `_find_optimal_beacon` branches on
  `Managers.state.main_path:path_type()`. Only `"linear"` uses the main-path rule above; anything else
  (Expeditions, the Psykhanium horde mode) uses `_find_nearest_beacon_with_distance`, which takes the
  beacon closest to the midpoint of the living squad in a straight line and needs no main path. A client
  loses its main path at the first Expedition location change and never gets it back, so the mod runs
  that rule without one. On a non-linear path there is no point on a route to stand behind, so no
  run-back or stay-behind line is drawn, and map practice shows the points without lines.
- **Safe-zone beacons are matched, not excluded.** The game compares each beacon's `safe_zone()` against
  the system's `_safe_zone_spawn` flag. Only the Expedition server sets that flag, so the mod also reads
  the client's own expedition state (`in_safe_zone`).
- **Expedition respawns can be blocked.** When the Expedition timer runs out, the server stops beacon
  respawns until the team reaches the safe zone, where it spawns the dead at the entrance. The timer fires
  `expedition_block_player_respawn` on every client, and the mod shows no respawn marker until
  `in_safe_zone` or `left_safe_zone`. The block at a safe-zone door defence is server-only and not seen.

All main-path math goes through `MainPathQueries` (an `EngineOptimized` query registered on every
client). The `MainPathManager` methods (`ahead_unit`, `travel_distance_from_position`) are dead on
clients: they depend on nav spawn points that only the server builds, and Darktide missions run on
dedicated servers. The furthest-ahead distance is computed locally by projecting every living player
unit onto the path and taking the max.

### Known blind spot

`_priority_respawn_beacon` overrides everything when a mission forces a specific beacon, but
`make_respawn_beacon_priority` opens with `if not self._is_server then return end`, so on a client it is
always nil. A scripted section that forces a beacon will be mispredicted and there is no client-side
signal that it happened.

## Notes

- Refresh cadence is about 0.3s. Markers clear on rescue/respawn and on mission end.
- **"Markers through walls" off hides a marker while something is in the way** (since 1.5.1; before
  that the checkbox did nothing). `template.check_line_of_sight` only makes the HUD queue a raycast
  (`hud_element_world_markers.lua:441`) and store `marker.raycast_result`; the HUD never acts on it, so
  the template sets the flag on its own per-marker copy and fades the widget out on a hit. The game's
  callback calls any hits table a hit for a marker without a unit, and a clear ray can come back as an
  empty table, so a hook on `_async_raycast_result_cb` reads the hit count for this mod's markers. The
  BossThresholds 0.3.0 pattern.
- **A HUD rebuild forgets every marker id.** The game destroys your HUD when your corpse despawns and
  while you are hogtied, and builds a new one when you are freed. Each new marker element starts its ids
  at 1, so the mod forgets every id on the element's init and destroy, without sending a remove, and adds
  its markers again on the next refresh. Before 1.5.1 the markers did not come back after your own
  death, and an old id sent to the new HUD could remove an unrelated marker.
- World markers are hidden while the F4 mod menu is open (DMF registers its view without `allow_hud`,
  which fails the `in_view` visibility group). A settings change lands on the first frame after the menu
  closes, never while the menu is up. Worth knowing before concluding a marker setting is dead.
- No pacing prediction, no path drawing, no offline cache, no line rendering. Through-wall world
  markers only.
- **No world markers while you spectate, by the game.** `HumanGameplay._handle_huds` keeps your own HUD
  only while the camera follows your own living unit. Once your corpse despawns (5 seconds after death),
  and while you lie hogtied, it destroys that HUD and builds one from `hud_elements_spectator.lua`, which
  has no `HudElementWorldMarkers`. 1.5.0 forced the own HUD's element visible in its `dead` group, but that
  HUD is gone by then, so it never showed anything in a real mission. 1.5.1 appends a
  `HudElementWorldMarkers` to the spectator element list (a `hook_require`), built only while the mod and
  the option are on (`validation_function`), with the player HUD's own visibility groups. On that one
  element the add events drop every marker type but this mod's, with no callback, and `draw` checks the
  option; both are set on the element itself rather than as hooks, so they hold if the mod is switched off
  mid-spectate. The hud loader already loads this element's package for the whole mission.
- **Client-side and non-cheat.** Published on Nexus.

## Languages

English, German, Spanish, French, Italian, Japanese, Korean, Polish, Brazilian Portuguese, Russian,
Simplified Chinese and Traditional Chinese. Mod Options and the on-screen text follow the game's language,
which Steam sets per game: Properties, General, Language. Anything missing falls back to English.

Only the English is original. The other eleven were machine-drafted and have not been checked by native
speakers, and the game's own names for some terms could not be confirmed in every language, so wording may
not match the game exactly. Corrections are welcome on the Nexus page.

## Changelog

- **1.5.1**: Fixes from a review of 1.5.0 against the game source.
  The markers really do stay up while you are dead and spectating now, and while you are hogtied. 1.5.0
  aimed at a HUD the game has already destroyed by then (see Notes), so the option did nothing in a real
  mission. The spectator HUD now gets a marker element that takes only this mod's markers.
  After your own death and rescue the markers come back: the HUD rebuild left the mod holding marker ids
  from the old HUD, so nothing was re-added, and an old id could remove an unrelated marker.
  Map practice numbered labels read "Respawn 1" and "1 ends" again instead of
  "<practice_respawn_numbered>", and no longer put DMF errors in chat. The 1.5.0 translations asked for
  the label text without its number.
  A held respawn follows the game moving it: once the rearmost free player is 30m past a hogtied
  teammate, the game teleports them, and the held beacon, forward. The mod now reads the hold from where
  the hogtied players stand.
  New "Stay behind | -Nm" line on the active beacon's own line: push past it and the respawn moves on to
  the next beacon. The 1.2.1 label could never appear on the run-back line.
  "Markers through walls" works when unticked (BossThresholds 0.3.0's pattern).
  Expeditions and the Psykhanium horde mode: the respawn marker no longer needs the main path, which an
  Expedition client loses after the first location; no lines on those maps, map practice included; no
  marker while respawns are blocked after the timer runs out; safe-zone beacons are recognised.
  Switching the mod off mid-mission only hides the markers; the model keeps running, so switching it back
  on does not start from an empty history. The mission-end reset runs once, on leaving.
  The "Enabled" checkbox is gone: nothing read it. DMF's own switch in the mod list is the one that works.
  The server-only has_players_waiting_to_spawn signal is no longer used, so solo play and live missions
  show markers by the same rule.
  The markers module no longer loads its own second copy of beacons.lua.
  No percent sign reaches the console log: it is written " pct". With DMF's "Output Logs to Developer
  Console" option on, the game's own print formats a log line again, and a "%" closes the game (it did
  with Ritual Danger Zones 1.4.0 on 2026-10-11). The chat announcement lines carry teammates' names.
- **1.5.0**: The markers stay up while you are dead and spectating, seen from the teammate
  you are watching. The game hides every world marker while the local player is dead (see Notes), which
  hid the respawn marker from the one player it is about. Only this mod's markers are switched back on;
  pings, objectives and other mods' markers stay hidden while you are dead, as before. New option "Show
  markers while you are dead and spectating", on by default. Requested by a player.
  Also new and off by default: "Announce a closer respawn in chat". When a teammate dies and falling
  back 40m or less would move their respawn at least 25m closer, one message goes to the mission chat
  saying how far the front player should fall back, so players without the mod can act on it. Once per
  death, after a random wait of 0.5 to 2.5 seconds, and skipped if another player's Respawn Rewind
  announced it first. Requested by a player.
  Also new: twelve languages. Mod Options, the marker labels and the chat announcement follow the game's
  language (see Languages); the marker words were English-only text in the code. The chat message keeps
  its English "[Respawn Rewind]" prefix in every language, since that is how other copies recognise it.
  The eleven translations are machine-drafted.
  Also fixed: no engine main path query while no path is registered. An expedition unregisters the main
  path at every location change while gameplay carries on, and an engine query in that window is an
  access violation no Lua error handler catches (found by BossThresholds 0.3.2 from an exp_wastes crash
  log). The per-refresh work already checked; the `rr_perf` and `rr_beacons` commands did not. The check
  now sits inside the projection itself, and `tools/lua-harness/rr_expedition.lua` calls every public
  `Beacons` function with the path unregistered.
- **1.4.2**: Fixed the two causes of nearly every wrong respawn prediction, both confirmed against
  the game source. First, hogtied players no longer count toward the furthest-ahead distance.
  `SideSystem._update_frame_tables` builds `valid_player_units` with
  `valid = not PlayerUnitStatus.is_hogtied(character_state_component)`, and
  `PathTypeLinear.update_progress_on_path` takes the furthest-ahead player from that list, but
  `ahead_distance()` counted every living unit. A teammate who has just respawned lies hogtied at their
  beacon, usually ahead of everyone who can still move, so they pinned the distance to the beacon
  itself and the rule asked for the next one along. `ahead_owner()` gets the same filter. The
  euclidean rule for non-linear paths is untouched, because `_find_nearest_beacon_with_distance` uses
  `alive_players()`, which does include hogtied players.
  Second, the held beacon now survives between respawn episodes. `_update_hogtied_players` releases
  `_current_active_respawn_beacon` only when nobody is hogtied, but `end_episode()` cleared the mod's
  latch whenever nobody was waiting to respawn. A teammate left hogtied while the team pushed on meant
  every later death went back to their beacon, often hundreds of metres behind, while the mod re-picked
  from scratch. The latch now holds while anyone is hogtied, and each observed respawn latches to the
  beacon the player actually appeared at, which is the game's held beacon read directly rather than
  predicted.
  While a beacon is held the hold-back marker is hidden, because falling back cannot release a hold;
  only freeing the hogtied teammate does. It returns on the first refresh after the hold releases.
  The respawn log line gains `shown=`, the beacon the marker was displaying. The existing `predicted=`
  recomputes the rule at the moment of respawn, which ignores the hold and counts the just-respawned
  player, so it was never a fair measure of the marker. Rescoring the September logs by `shown` put
  the old build at 72% (234 of 326), not the 27% `predicted` implied, and 75 of its 88 real misses
  were the held beacon. First test of 1.4.2: 6 of 6, across two waves of three bots respawning into a
  held beacon, with the run-back pulling the respawn earlier in both.
  Checked against game 1.13.0: nothing the mod calls was removed, `main_path_queries` and
  `respawn_beacon_system` are unchanged, and the hogtied rule in `side_system` is intact.
- **1.4.1**: The respawn marker can be turned off on its own, leaving just the hold-back point. There
  was no setting for it: the only thing that looked like one was "Show respawn points" under Map
  practice, which governs the practice layout and does nothing to the live marker. Reported on Nexus by
  a user who turned that off and found the blue marker still there during a mission. That practice
  option is now labelled "Show the points", so the two no longer read as the same switch.
  Also stopped the live path tearing down the map-practice set. `Markers.sync` fell back to
  `teardown_all` whenever `compute()` declined to return a model, which happens for ordinary reasons
  (no matching beacons, nobody alive to measure from) and has nothing to do with the practice layout. It
  now tears down only the two live markers, so a layout you asked to keep stays up for the mission.

- **1.4.0**: Marker size and the new marker icon setting now reach markers that are already on screen.
  Both were read once, at marker-add time: the template bakes its size into the widget when the marker
  is created, and the base HUD only resizes a template that declares `scale_settings`, which this one
  does not. The icon was captured into `marker.data` at add time and the refresh paths updated text and
  colour but not icon, while the practice set was rebuilt only when its own toggles changed. So the
  slider and the dropdown moved and nothing on screen did. Both values now travel through `marker.data`
  every tick, and the template applies them to the live widget whenever they differ. Added the icon
  setting itself (seven choices, every path taken from a shipped world-marker template rather than
  guessed) and lowered the size floor from 24 to 8.
  The safety margin is now visible when it changes. Position markers box their world position at
  add-time and cannot be moved afterwards, so the hold-back marker, keyed only by the beacon it belongs
  to, took the refresh path on a margin change and kept its old position while only its label moved. It
  is now keyed by the line's distance along the path as well, compared with a half-metre tolerance so
  float noise cannot re-add it every tick and flicker it. The practice lines ignored the margin
  entirely, drawing the raw computed threshold while the mod steered to a different one; they now carry
  the same margin, and the margin is part of the practice signature so changing it re-places the set.
  That makes practice mode the place to tune the margin, since it is on screen while you walk the map
  instead of only while somebody is dead.
  Stopped treating a backfilled bot as a dead player. A bot that replaces a leaver has a player entry
  before it has ever spawned, which through the unit-based inference looks identical to a teammate
  awaiting respawn, so the markers came up for a player who had not died and stayed up until the slot
  was filled by a human. Awaiting-respawn now requires having seen that player alive at least once this
  mission.
  Also logs one line per respawn comparing the predicted beacon against the one the game actually used,
  with the margin that would have reconciled them. Twelve samples so far say a single margin cannot: the
  error is per-beacon geometry, from projecting onto the nearest point of the whole route where the game
  projects onto the one path segment owned by the navmesh group a position sits in. Rebuilding those
  groups client-side is the real fix and is not in this release.
- **1.3.1**: Stopped wrapping `HudElementWorldMarkers.update` to re-register the marker template. That
  hook ran every frame and called through to the base update, which walks every world marker the game
  and every other mod has registered, so a profiler charged all of it to this mod. Reported on Nexus as
  0.7ms/frame while the mod's own per-refresh work measures about 25 microseconds (`rr_perf`). Whether
  it appeared at all depended on load order, since a monitor can only wrap hooks from mods that load
  after it. Now hooks `_template_by_type`, which the game calls at marker-add time, costs nothing per
  frame, and is a stronger guarantee than the update hook was.
  Added a run-back safety margin setting, **defaulted to 0**. Our beacon distances cannot match the
  game's: `PathTypeLinear._information_from_position` projects onto the segment belonging to the nav
  spawn-point group a position sits in, and `nav_spawn_points()` is server-only, so the fallback is an
  unconstrained `closest_position` that lands further along. Measured 146.1 against a game value of at
  most 138.9 on one map. The margin subtracts from both the selection threshold and the hold-back line
  from one place, so the marker and the prediction cannot disagree. Left at 0 pending a measurement
  across more than one map.
- **1.3.0**: Added the map-practice layout: every respawn point and the line that governs it, shown at
  once, off by default, with toggles for the points, the lines and the numbering. Placed once per
  mission and never refreshed, so it costs nothing per tick.
  Fixed the run-back point being wrong where the route runs wide. Progress was credited only when a
  player was within `ON_PATH_MAX_OFFSET` of the route centre, and past the first beacon on one map that
  offset reads 22m, so progress froze at 91.4 while the player walked on to 127.0. The mod then fed a
  stale distance into the beacon rule and predicted a nearer respawn than the game chose. A projection
  is now believed if it is near the route OR continuous with the last credited value (within
  `MAX_STEP`), which keeps the objective-room protection intact because that failure is a jump, not a
  drift. Verified against two missions: predicted beacon 2 with a downed bot holding the team's
  furthest-ahead position, predicted beacon 1 once the living bot followed the player back, and the
  game agreed both times.
- **1.2.1**: Corrected the 1.2.0 latch. `fixed_update` reads
  `self._priority_respawn_beacon or self._current_active_respawn_beacon` before calling
  `_find_optimal_beacon`, which reads as a latch for the whole respawn, but a few lines later in the
  same tick `_update_hogtied_players` clears `_current_active_respawn_beacon` whenever the hogtied
  count is zero. So the hold survives only while somebody is hogtied; an ordinary death re-picks every
  tick from the live ahead-distance, and that live re-pick IS the hold-back mechanic. 1.2.0 froze it.
  The latch is now conditional on a hogtied player, read from the same replicated `character_state`
  component as `dead`. Also: the hold-back marker now reports a signed offset against its line with a
  switching label ("Run back | 29m" past it, "Stay behind | -12m" behind it), since the old label read
  as an instruction to travel when it was really slack. Awaiting-respawn is detected from
  `character_state.state_name == "dead"` rather than waiting for the player unit to disappear.
- **1.2.0**: Matched three parts of the game's beacon rule the mod was missing, all read from
  `respawn_beacon_system.lua`. The chosen beacon is now latched for the respawn episode instead of
  recomputed every tick: the game reads
  `self._priority_respawn_beacon or self._current_active_respawn_beacon` and only re-picks when both
  are nil, so recomputing walked the marker forward while the game stayed put. `path_type` is now
  honoured, because `_find_optimal_beacon` uses a different rule entirely on non-linear paths (nearest
  beacon to the midpoint of the living squad, no main path involved) and the mod had been applying the
  linear rule everywhere. Safe-zone beacons are matched against the system's `_safe_zone_spawn` flag
  rather than excluded outright, which is what the game does. `rr_beacons` now reports `path_type`,
  `safe_zone` and `latched`. Verified in a live run: team progress advanced from 84.8 to 189.1 while
  the marked beacon held at 146.1.
- **1.1.1**: Fixed the predicted beacon jumping forward early on maps with a locked objective room.
  Team progress was taken by projecting each player onto the nearest point of the main path, which
  answers "which bit of the route is closest to you", not "how far have you got". An objective room
  sits off the route, so a player inside one projects onto whatever path point is nearest, often well
  ahead of where they have actually reached. The game does not advance there, so the mod disagreed
  with it. Progress is now only credited when the player is demonstrably near the path, holding the
  last trusted position otherwise.
- **1.1.0**: Fixed the mod doing nothing in live missions. 1.0.0 read main-path distances through
  `MainPathManager` (`ahead_unit`, `travel_distance_from_position`), which silently return nil on
  clients because their nav-spawn-point inputs are server-only. Since live missions run on dedicated
  servers, the mod only ever worked under SoloPlay, which is how it passed testing. All main-path
  math now goes through the client-safe `MainPathQueries`, and the furthest-ahead distance is
  computed locally from living player positions. Also fixed a finiteness guard that accepted nil.
- **1.0.0**: Initial build.

## Credits

The respawn beacon model (beacon fields, the ahead-distance selection rule) was understood by reading
**RitualZones** (Nexus 687, LAUR3HTE). Implementation is original and built on the game's own systems.
The Nexus page credits LAUR3HTE.
