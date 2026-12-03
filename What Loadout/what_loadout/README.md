# What Loadout

Version **0.8.0**.

See your team's weapons, stats, blessings, perks, signature talents and curios in one place. Save builds to a local library, inspect them later and apply their talents or matching equipment you already own.

## Requirements

- [Darktide Mod Loader](https://www.nexusmods.com/warhammer40kdarktide/mods/19)
- [Darktide Mod Framework](https://www.nexusmods.com/warhammer40kdarktide/mods/8)
- [True Level](https://www.nexusmods.com/warhammer40kdarktide/mods/156) (optional; adds prestige/level-sum and Havoc badges)
- [What Stats](https://www.nexusmods.com/warhammer40kdarktide/mods/1224) (optional; adds statistics and captured loadouts in run history)

Disable Loadout Monitor when using What Loadout; their displays overlap.

## Installation

1. Install the required mods above.
2. Extract What Loadout into `mods`, so `mods/what_loadout/what_loadout.mod` exists.
3. Add `what_loadout` on its own line in `mods/mod_load_order.txt`, then start Darktide.

Settings are under **Mod Options > What Loadout**.

To update, exit the game, delete the old `mods/what_loadout` folder and extract the new version. Keep its load-order entry. Settings and saved builds are stored elsewhere and survive an ordinary update.

After a Darktide update, run `toggle_darktide_mods.bat` from the game directory if mods stop loading.

## Cards and Controls

| Where | Control and display |
| --- | --- |
| Lobby | Full dossiers appear by default. The game's loadout-toggle input cycles dossier, vanilla weapons and vanilla talents. |
| Mission | Hold Tactical Overlay for compact melee/ranged weapon cards beside human players' HUD panels. |
| Mourningstar | `F9` toggles full party dossiers, including your own card in solo play. `Esc` also closes them. |
| Mission end | `Tab` cycles dossiers and the clean character view, or joins Scoreboard's page cycle. |

Keybinds, visibility and placement can be changed in Mod Options. Opening the Mourningstar dossiers frees the mouse and pauses camera/gameplay controls until you close them.

Hover blessings and signature talents for full descriptions. Hover a player name in the lobby, the Mourningstar or a saved build in the library for their build summary: health, toughness, melee/ranged stamina, static bonuses from talents and gear, and peak values for talent effects that scale during combat. Bonuses for gear, abilities or a companion the build lacks are left out. Teammate buffs and current combat state can change in-mission values.

Curio sums show the three curios' contribution. Missing numeric data appears as `?`. With True Level, prestige badges fall back to normal level until prestige data is available.

**Show short blessing descriptions** adds authored summaries where the blessing and language are supported. Other entries show rank and name, with full descriptions on hover. Enhanced Descriptions' enabled replacements appear in the full tooltip. To contribute summaries, see the [included guide](scripts/mods/what_loadout/BLESSING_SUMMARIES.md).

### With What Stats

What Stats supplies the end-screen board when both mods are enabled. Hover a player name on its end or history board for their captured dossier. What Loadout's lobby, Mourningstar and mission cards remain available.

Captured dossiers can include complete builds and True Level badges. Historical build saving and import depend on the data recorded at the time.

## Saved Build Library

To save one build, click the player's name on a full dossier, then click the same name again within **five seconds**. This works on lobby, mission-end and `F9` party cards, including your own, and on What Stats boards.

Press `F8` in the Mourningstar to open the library. Select a build to inspect its equipment and talents, add notes, preview the talent tree, use **APPLY BUILD**, or delete it with confirmation. Use reload after editing or replacing the library file outside the game.

To save all currently available player builds, enter `/wl_dump_all` in chat. Identical equipment and talents are deduplicated regardless of character name; changed builds remain separate entries.

Builds are stored locally in:

- Steam: `%APPDATA%/Fatshark/Darktide/what_loadout_builds.json`
- Microsoft Store: `%APPDATA%/Fatshark/MicrosoftStore/Darktide/what_loadout_builds.json`

`/wl_export_path` shows the exact path. The library is saved when you confirm a build save or use `/wl_dump_all`.

### Import a Build

1. Switch to the operative who should receive the build and open their editable **Talents** screen.
2. Press **IMPORT BUILD**, or select a saved build in the `F8` library and press **APPLY BUILD** to open it here.
3. Choose **TALENTS**, **EQUIPMENT** or **BOTH**, select a build and press **PREVIEW**.
4. Review the talents and equipment. Hover equipment rows for comparisons; click a weapon row to select another owned weapon from the same pattern or keep the current weapon.
5. Press **APPLY**. If a partial talent import is needed, review the skipped selections and tier changes before confirming **FORCE APPLY**.
6. Close Inventory normally so Darktide synchronizes the changes.

Talents require a build from the same class and affect the main talent tree; specialization nodes are excluded. Equipment can use a build from any class, but matched items must be owned, compatible with the operative and eligible for their level and unlocked slots. Unmatched slots keep their current items. **BOTH** applies equipment followed by talents.

Equipment import equips selected items with their existing bars, perks and blessings. If inventory, preset, matching settings or mark availability change during the preview, the import refreshes it while keeping your manual weapon choices. Review the refreshed preview and apply again. Failed imports keep the preview open; the console log identifies the failed recheck.

### Equipment Matching

Choose **Equipment import matching** in Mod Options:

| Mode | Automatic rule |
| --- | --- |
| Exact (default) | Match weapon bars, perk/blessing types, ranks and rolls, or curio bonus and perks. |
| Equal or better | Keep the same types; accept equal or improved values. |
| With tolerances | Permit configured shortfalls in bars and trait ranks. Rolls within a rank must remain equal or better. |
| Similar weapons | Match weapon pattern and perk/blessing types with any values. Curios still use Exact. |

**Weapon bar tolerance** uses percentage points: 5 permits a 75% bar for a saved 80% bar. It defaults to 5; **Perk and blessing rank tolerance** defaults to 0. Both apply only to With tolerances. Manual weapon selections may have different perks or blessings; review the comparison.

**Automatically change weapon marks on import** is off by default. Enabling it changes matched weapons to the saved mark when unlocked, using the game's handling of incompatible skins and equipped charms. This changes the owned item, including other presets using it. The preview explains mark differences and locked or unavailable marks. Completed mark changes remain if a later step fails or import is interrupted.

### Older Builds

Older library files still load. A saved talent tree with an unknown or changed version can be previewed, but normal talent import requires a matching current tree. **FORCE APPLY** applies valid selections that fit the available points and reports skipped nodes or adjusted tiers. Capture a fresh build when possible.

Older equipment captures remain usable when they contain enough detail for matching. Missing player data must finish loading before it can be displayed or saved.

## Themes and Appearance

Under **Mod Options > What Loadout > Theme**, choose **Classic**, **Monokai**,
**Dracula**, **Nord**, **Gruvbox**, **Everforest**, **Solarized Dark**,
**Rosé Pine**, **Red** or **High contrast**, or edit individual UI colors and
opacity with the color pickers. Changes apply live and are saved independently
for each What mod. A preset replaces that mod's active UI colors; **Custom**
restores its separately saved palette. Manual color edits and imports save as
Custom. Classic restores the original colors.

The presets emphasize each theme's distinct character, with some favoring
visual flair over everyday practicality. Treat them as starting points and
adjust the colors and opacity to suit your screen and taste.

Stat-category and item-rarity colors stay unchanged in Loadout. Your theme also
applies to its dossiers shown inside What Stats. After updating from an earlier
palette version, select another preset and switch back to apply its revised
colors and opacity.

### Import a VS Code Theme

**Import VS Code theme > Import from clipboard** imports named UI colors from
a copied [vscodethemes.com](https://vscodethemes.com) theme link, or a copied
theme JSON or JSONC file. Panels, text, borders, hover and selection colors map
to their corresponding roles. Missing roles and your current opacity settings
stay as they are; the result is saved as **Custom**.

A pasted theme that inherits another file needs VS Code's **Developer:
Generate Color Theme from Current Settings** first; links resolve that
themselves. You can also import a `workbench.colorCustomizations` object.

## Settings and Commands

Mod Options controls cards, keybinds, equipment matching and notifications. **Notification destination** selects popup, chat or both; the first name-click save prompt always appears as a popup.

**Player names** uses consistent made-up names for screenshots and videos, shared with What Stats, either in What Loadout or everywhere, including the game's own screens and other mods. Saved builds keep real names.

| Command | Action |
| --- | --- |
| `/wl_dump_all` | Save all available player builds. |
| `/wl_export_path` | Show the library file path. |
| `/wl_test` | Run four in-game checks for JSON, build saving, module wiring and UI colors. |
| `/wl_debug geometry` / `/wl_debug assets` | Inspect card layout or weapon assets. |

Other diagnostic commands: `/wl_dump` for local equipment, `/wl_party_dump` for party membership, and `/wl_mem` for Lua heap and widget counts.

## Troubleshooting

- **Mod missing:** check the folder, load-order entry and DMF. Re-enable the loader after game updates.
- **Empty teammate card or failed save:** wait for their profile to load, then reopen the cards or retry `/wl_dump_all`.
- **Talent import refused:** check class and tree compatibility in your own editable Talents screen. Preview older builds before using FORCE APPLY.
- **No equipment match:** wait for inventory to load, check matching settings and hover the unmatched slot for its reason. Select another eligible weapon or keep the current item.
- **End-screen key conflict:** rebind **End screen cycle key** in Mod Options.

## Development

What Loadout is now being developed with the help of AI coding assistants.

## Third-party Libraries

[lunajson 1.2.3](https://github.com/grafi-tt/lunajson) by grafi, MIT license, with a local buffer-reuse patch. The original license is included in the package.

The non-Classic presets are built from MIT-licensed editor themes.
Attribution, source links and MIT notices are bundled in
`scripts/mods/what_loadout/what_common/theme-palette-licenses.txt`.

## Uninstallation

Exit Darktide, remove `what_loadout` from `mods/mod_load_order.txt` and delete `mods/what_loadout`. The saved-build library remains in AppData; delete it separately if you want to remove saved builds.
