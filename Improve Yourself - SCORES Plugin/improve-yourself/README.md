# Improve Yourself

Version 1.1.5

Improve Yourself is a visualization plugin for Scores. It turns raw score rows
into compact graphs, comparison bars, goals, and role-oriented feedback in the
Tactical overlay, at the end of a mission, and in Scores History.

Scores remains responsible for collecting statistics, saving match history,
player inspection, and navigation. Improve Yourself supplies the alternative
visual presentation and an additional four-category Damage Taken breakdown.

## Requirements

- Darktide Mod Framework
- Scores 1.1 or newer

Scores must be installed and enabled. Improve Yourself stays inactive and
reports the missing dependency if Scores is unavailable.

Do not run Scores and Scoreboard II together.

## Installation

1. Extract the archive into your Darktide `mods` directory so the resulting
   folder is `mods/improve-yourself`.
2. Add `scores` to `mod_load_order.txt`.
3. Add `improve-yourself` on the next line, after `scores`.
4. Fully restart Darktide.

## Main features

- Tactical performance visualization inside Scores' live overlay.
- Visual Victory Board at the end of a mission.
- Visual Scores History with an in-place `Show numbers` / `Show bars` toggle.
- Configurable default History view.
- Goal-oriented and team-comparison color modes.
- Six configurable playstyle roles with automatic best- and second-role
  recommendations.
- Defense, Offense, Combat Quality, and Teamplay presentations.
- Damage Taken split into Area, Ranged, Melee, and Other.
- Friendly source summaries for each Damage Taken category.
- Configurable Damage Taken bar sources without discarding recorded damage.
- English, German, and Simplified Chinese interface text.
- Automatic layout compaction when Scores rows are disabled.
- Disabled Scores metrics are also excluded from goals, praise, and role
  evaluation.
- Valid zero-event values appear as `--`; missing data in older History entries
  appears as `NO DATA`.

## Scores integration

Improve Yourself respects Scores' row-visibility settings across Tactical,
Victory, and History. Damage Total, Damage Taken, damage sources, and Objectives
remain visible because Scores does not provide row toggles for those datasets.

When `Split Kill Tiers` is disabled in Scores, the Swarmer, Elite, and Special
bars are hidden together. No synthetic combined-kills value is created.

Improve Yourself does not create a separate match-history archive. Its hidden
damage-source values and source labels are stored in the corresponding Scores
entry. History matches saved before damage-source tracking was available keep
their Damage Taken total but show `NO DATA` for the unavailable breakdown.

## Developer diagnostics and testing

Diagnostics are optional and disabled by default.

- `/iy_debug_damage` starts or stops a manual incoming-damage capture.
- `/iy_reset_damage` clears the live Damage Taken state, useful in the
  Psykhanium.
- `/iy_eom_test` previews the mission-end board using the latest saved Scores
  History entry. Press Escape to close it. The preview does not save another
  History entry or announce end-of-mission scores.
- `Automatic damage diagnostic per mission` writes one timestamped report per
  mission when enabled in the Developer settings.

Reports are written to:

`%APPDATA%/Fatshark/Darktide/scores_history/v1/`

The manual report is overwritten by the next manual capture. Automatic reports
use timestamped filenames.

## Compatibility and fallback behavior

- Compatible with Scores 1.1 and newer.
- Verified against Scores 1.5, including its absolute Coherency percentage and
  newly tracked Critical Hit and Ranged Accuracy values.
- Scores remains available as the numerical fallback if the visual end board
  cannot be prepared.
- Scores History auto-save is optional. If disabled, the end board uses Scores'
  finalized live data.
- Existing Scores History remains intact. Improve Yourself never deletes saved
  matches or rewrites Scores settings.

## Version 1.1.5

- Added compatibility with Scores 1.7's mission-end scoreboard movement.
- Protected Improve Yourself's hosted bar and label geometry from Scores'
  early offset initialization while preserving the complete board animation.

## Version 1.1.4

- Added a separate `Manage Damage Sources` options section.
- Damage Taken bars can omit Melee, Ranged, Barrel Fire, Barrel Explosions,
  Falling, Corruption, Warp/Overheat, Self Damage, and Untracked Damage.
- Display filters apply consistently to Tactical, Victory, and History
  evaluation while the complete raw damage record remains intact.
- New History entries persist numeric subtotals for every filterable source.
- Older History entries use their saved source labels only when an exclusion
  can be applied without estimating an unknown split.
- Trapper net damage is classified as Corruption rather than Untracked.
- Fixed a History rendering error while damage-source filters were active.
- Verified compatibility with Scores 1.5.

## Version 1.1.3

- Fixed `/iy_eom_test` replacing the hook that injects hidden Damage Taken
  source rows into Scores History entries.
- Restored persistent Area, Melee, Ranged, and Other breakdowns for newly saved
  matches and subsequent `/iy_eom_test` or History viewing.
- Mission-end rendering now supplements a newly finished Scores entry from the
  still-valid live tracker if its hidden source rows are unexpectedly missing.
- Consolidated preview save suppression and damage-row injection into one
  Scores History-save hook, preventing future hook displacement.
- Verified compatibility with Scores 1.5.

## Version 1.1.2

- Fixed the Improve Yourself Victory Board appearing as an empty overlay over
  Scores when the regular Scores board is selected in Mod Options.
- Applied History's proven single-wrapper numbers/bars architecture to the
  mission-end board so Scores and Improve Yourself never draw simultaneously.
- Prevented either Tactical Overlay from drawing over an active mission-end
  board.
- Added `/iy_eom_test` to preview the mission-end board using the latest saved
  Scores History entry without replaying a complete mission.
- Press Escape to close the preview and restore the normal gameplay and HUD
  state; real mission-end screens remain unaffected.
- Prevented previews from saving duplicate History entries or announcing
  mission-end scores.
- Added Scores 1.3 compatibility for the new absolute Coherency percentage;
  older History entries retain their legacy conversion.
- Scores 1.3 Critical Hit and Ranged Accuracy tracking feeds the existing
  Combat Quality panel automatically when those Scores rows are enabled.

## Version 1.1.1

- Added DMF's new `info.json` metadata file for mod-manager support.
- Updated the published author name to Artayos across package metadata.
- Confirmed that Improve Yourself does not use the deprecated DMF text-input
  widget and requires no settings migration for the major DMF update.

## Version 1.1.0

- Added complete Simplified Chinese localization for Mod Options, Tactical,
  Victory, and Scores History views.
- Moved Improve Yourself's player-facing labels, roles, metrics, status text,
  and known damage-source/enemy names into the localization file.
- Damage sources remain stored under stable identifiers and are translated
  only for display, allowing existing History entries to use the active
  language.
- Added language-aware English fallbacks so missing translations cannot pass a
  nil value into a text widget.
- Fixed the Defense counter-title crash found while testing Scores History in
  Chinese.

## Version 1.0.4

- Fixed a Scores History crash caused by the Defense counter titles being
  overwritten with `nil` while the visual bars were populated.
- Removed the temporary History renderer diagnostic; the fix is applied at
  the incorrect title assignment itself.

## Version 1.0.3

- Prevented localized IY board definitions from ever supplying a nil text
  value to Darktide's renderer when they are loaded inside Scores History.
- Added a language-aware direct fallback to the IY localization table, with an
  English fallback, without changing Darktide or Scores localization globally.

## Version 1.0.2

- First attempted safeguard for the non-English Scores History crash.
- Superseded by the complete IY text-pass fallback in version 1.0.3.

## Version 1.0.1

- Added Simplified Chinese (`zh-cn`) localization.
- Made Tactical, Victory, and History interface text localization-aware.
- Localized Mod Options, goals, roles, metrics, comparison labels, praise,
  status text, damage categories, and damage-source names.
- Existing Scores History entries remain compatible; damage-source identifiers
  are translated only when displayed.

Chinese text was initially machine-translated. Corrections from native speakers
are very welcome.

## Version 1.0.0

- First public release as a dedicated Scores plugin.
- Tactical, Victory, and History visualizations share the finalized layout.
- Scores row settings control visibility and evaluation consistently.
- Dynamic centering and panel compaction cover all supported metric states.
- Damage Taken includes the four-category source breakdown and adaptive labels.
- Combat Quality and Defense comparisons retain correct Best/You/Worst
  alignment in all supported views.
- Development-only test notes and packaging remnants have been removed from the
  release package.

## Credits and development disclosure

Created by Till with development assistance from OpenAI.

Improve Yourself is an independent plugin for Scores. It uses Scores' public
mod interfaces and runtime data but does not redistribute Scores files.
