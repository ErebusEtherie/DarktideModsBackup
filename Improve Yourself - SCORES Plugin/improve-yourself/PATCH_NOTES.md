# Improve Yourself 1.1.5

- Fixed corrupted Victory Board bar and label positions with Scores 1.7.
- Preserved Scores' mission-end board movement without allowing it to rewrite
  Improve Yourself's internal widget geometry.

# Improve Yourself 1.1.4

## Damage source display controls

- Added a separate **Manage Damage Sources** options section.
- Melee, Ranged, Barrel Fire, Barrel Explosions, Falling, Corruption,
  Warp/Overheat, Self Damage, and Untracked Damage can be included or excluded
  from Improve Yourself's Damage Taken bars and evaluation.
- Every source is enabled by default, preserving the existing display.
- Filtering affects Tactical, mission-end, and History bars, team shares,
  goals, rankings, and feedback consistently.
- All incoming damage continues to be tracked and saved regardless of the
  display settings.
- New History entries persist numeric source subtotals so their filters can be
  changed later.
- Older History entries now exclude a complete Area or Other category when
  its saved labels contain only known sources that are all disabled. Ambiguous
  mixed categories remain intact rather than inventing an unknown split.
- Trapper net damage is classified as Corruption instead of Untracked. Normal
  enemy hits received while netted retain their original damage category.
- Fixed a History rendering error that could occur while damage-source filters
  were active.
- Verified category totals, filtered team shares, Tactical/Victory parity, and
  History persistence against Scores 1.5.

# Improve Yourself 1.1.3

## Fixes

- Fixed `/iy_eom_test` replacing the damage tracker's Scores History-save
  hook. Normal mission saves once again receive IY's hidden Area, Melee,
  Ranged, and Other Damage Taken rows.
- Consolidated synthetic-preview save suppression and damage-row injection
  into one hook. EOM previews still create no duplicate History entries.
- Mission-end rendering now supplements a newly finished Scores entry with
  the still-valid live damage-source totals if its hidden rows are unexpectedly
  missing.
- Saved History entries and `/iy_eom_test` previews remain isolated from
  unrelated live tracker data.
- Verified against Scores 1.5's History-save method and row serializer.

# Improve Yourself 1.1.2

## Fixes

- Fixed the Improve Yourself Victory Board appearing as an empty overlay over
  Scores when the regular Scores board is selected in Mod Options.
- Mission-end board selection now uses the same proven switching architecture
  as Scores History: either Scores or Improve Yourself is shown, never both.
- Prevented Tactical Overlays from overlapping the mission-end board.
- Preserved the regular Scores board as a fallback when the Improve Yourself
  Victory Board cannot be initialized.
- Added compatibility with Scores 1.3's absolute Coherency percentage while
  retaining the correct legacy conversion for older History entries.
- Scores 1.3's newly tracked Critical Hit and Ranged Accuracy values populate
  Improve Yourself's existing Combat Quality panel when enabled in Scores.

## Developer testing

- Added `/iy_eom_test` to open the mission-end board using the latest saved
  Scores History entry, without completing another mission.
- Press Escape to close the preview and return to normal gameplay.
- Previewing a match does not create duplicate History entries or post
  mission-end score announcements.
- All Improve Yourself debug commands use the `/iy_` prefix:
  `/iy_eom_test`, `/iy_debug_damage`, and `/iy_reset_damage`.

Requires Scores 1.1 or newer and Darktide Mod Framework. Verified with Scores
1.3.
