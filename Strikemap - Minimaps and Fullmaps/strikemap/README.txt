STRIKEMAP - a live minimap for Warhammer 40,000: Darktide
=======================================================

A minimap drawn from each mission's real floor plan, with teammates,
enemies, pickups, objectives and pings, plus a full-screen map and a Mission
Debrief that replays every run. Works as host or client.

WHAT IT SHOWS
- One floor at a time: the floor you are on as one solid plan with crisp
  walls, open doorways, thin ledges and step glyphs on every staircase; the
  floor directly below as a faint shape; pips on the rim when floors stack
  (25 missions baked; Expeditions are mapped live as you explore; other
  missions run markers-only)
- Enemies by group - monsters and bosses, specialists, elites, horde - as
  one clear symbol set (dot, diamond, triangle, heavy disc) with your own
  colours and sizes, optional per-enemy styles, and the game's icons as an
  alternative. Hordes show as soft density blobs, so a wave reads as a wave
- Sensor (default), Squad Sight, Your Sight or Everything: what the map
  reveals. Sensor always shows specialists and monsters in range and
  anything within 12 m; the rest needs a squad member's eyes
- New specialists carry their name for two seconds; threats past the edge
  are pinned to it with a chevron and pulse when new; markers on another
  floor get a small up/down arrow; a sleeping daemonhost shows its wake ring
- Teammates with class icons, slot-colour rings, health arcs once hurt,
  "needs help" badges with a tether to the trapper / hound / mutant holding
  them, a coherency ring, carried-item badges and optional names; Arbites
  cyber-mastiffs and other companions in their owner's colour; pings in the
  pinging player's colour
- Medicae stations with charges left, ammo, grenades, ammo and medical
  crates, stimms, containers, grimoires and scriptures, heretic idols and
  (optionally) crafting materials
- Objectives, doors and sealed paths, with short alerts when a route opens
  or extraction becomes available
- While you are dead the minimap follows the teammate you are watching
- Respawn point: while anyone is dead, the beacon they will come back to and
  the seconds left, chosen with the game's own rule from the lead player's
  progress, with a warning when guards will be posted there
- A flat full-screen map of the whole mission with your floor lit and keys
  to step through the floors; tilted perspectives as an option

CONTROLS (set them under Mod Options -> Strikemap -> Controls)
- Show / Hide Minimap, Full-Screen Map (toggle or hold), Zoom In / Out,
  Cycle Enemy Visibility, Floor Up / Floor Down, Mission Debrief

OPTIONS
Mod Options -> Strikemap has tabs for Map, Enemies, Enemy Types, Allies,
Pickups, Mission Debrief, Performance, Controls and Advanced. Colours use
DMF's colour picker (DMF 26.08.19 or newer); older DMF builds get named
colour lists instead and a reminder to update.

EXTERNAL MINIMAP INTEGRATION
Compatible mods such as Radar can render Strikemap's floor plans through an
optional public API while Strikemap keeps recording Mission Debriefs. The
contract is documented in COMPATIBILITY_API.txt. The switches are under
Advanced in Mod Options -> Strikemap.

CUSTOM HUD COMPATIBILITY
Custom HUD cannot safely move StrikemapElement: the map mixes direct geometry
with normal HUD widgets, and Custom HUD only moves the widgets. Add
`StrikemapElement = true` to Custom HUD's `_excluded_element_names` table and
place the map with Strikemap's own Position, Offset and Size options.

INSTALLATION
1. Install the Darktide Mod Framework (26.08.19 or newer) and Mod Loader.
2. Extract this archive into your Darktide `mods/` folder so you have
   `mods/strikemap/strikemap.mod`.
3. Add `strikemap` to `mods/mod_load_order.txt`.

REPORTING A PROBLEM
Turn on Advanced -> Show Tracking Status, or press Write Diagnostics File
under Performance (or type /strikemap_diag) while enemies are nearby, and
attach mods/strikemap/strikemap_diag.txt. It records the enemy source, sight
checks, map loading and timings.

CREDITS
- Navmesh map data for most missions from FunkTheMonk's darktide-maps
  (github.com/funkthemonk/darktide-maps) - thank you!
- Remaining missions recorded in-game with this mod's own tooling.
