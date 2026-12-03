# Lantern Loadout — Darktide mod, version 2.4.2

Imports a public or unlisted Gameslantern build into the **currently selected existing loadout slot**. Default hotkey: **Numpad 4**, configurable in Mod Options. The mod provides a native Darktide GUI, inventory comparison, current-tree talent validation, selectable crafting operations, separate confirmations, a local snapshot, and backend result verification.

**Fastest path:** copy a build link in your browser, press **Numpad 4** in the Mourningstar, check the Overview tab, press **Apply to loadout N**. The window picks the link up from your clipboard, downloads the page, and reviews it against your inventory and talent tree by itself. Nothing in your game changes until you confirm the Apply dialog.

**Status: source-verified implementation, offline-tested; live mutation validation pending.** A user screenshot confirms the window, public import, inventory review and crafting quotes on one installation. Applying to a loadout, real crafting, mark changes, and persistence across a restart still need in-game verification; start with an expendable loadout. No automated tests access a game account or backend. See [TESTING.md](TESTING.md) before enabling crafting. Research was performed on 2 and 5 October 2026 against the 1.13.1 client scripts; source revisions are pinned in [RESEARCH.md](RESEARCH.md).

**Auto Max Mastery is bundled.** When a build needs something only weapon mastery unlocks (a mark, a perk or blessing tier, a higher power cap), Overview shows a **Max mastery** button. It previews, then on a second press buys, upgrades and sacrifices grey copies at Brunt's within your Auto Max Mastery limits, and Lantern Loadout plans the build again when mastery is maxed. Auto Max Mastery keeps its own Mod Options, F8/F7 keys, `/amm` commands and Brunt's Armoury panel; see [AUTO_MAX_MASTERY.md](AUTO_MAX_MASTERY.md).

**Mastery list (Numpad 5).** Press **Numpad 5** (or `/ll_mastery`) to open the **Mastery** tab: every weapon family your class can use, with its mastery level and the XP left. Tick the ones you want (or **Select all not maxed**), press **Preview costs** (reads only) to see an estimated range of weapons, Dockets and Plasteel per family and in total, then **Max mastery**. One confirmation lists everything; the families are then maxed one after another, each as its own Auto Max Mastery run within your per-run limits. If a family's cost jumps above the preview or a run stops, the rest of the list is not started. **Stop** pauses after the current request.

Release history: see [CHANGELOG.md](CHANGELOG.md).

## Installation and dependencies

Windows PC Darktide is the supported platform for automatic URL imports. The mod uses the game's existing packages and fonts; it requires no additional asset pack, Python, browser extension, local web service, or Gameslantern login.

1. Install the [Darktide Mod Loader](https://github.com/Darktide-Mod-Framework/Darktide-Mod-Loader) and [Darktide Mod Framework](https://github.com/Darktide-Mod-Framework/Darktide-Mod-Framework) following their installation instructions. The Loader belongs in the game directory; DMF belongs in `mods/dmf`.
2. **With Vortex:** download with the "Mod Manager Download" button on Nexus (or drag the zip into Vortex), then enable and deploy it. Vortex puts the folder in `mods/` and adds it to `mod_load_order.txt` by itself; skip to step 4. **By hand:** extract this release so the layout is:

   ```text
   Warhammer 40,000 DARKTIDE/
     mods/
       dmf/
       LanternLoadout/
         LanternLoadout.mod
         info.json
         scripts/mods/LanternLoadout/*.lua
       mod_load_order.txt
   ```

3. Add a line containing `LanternLoadout` to `mods/mod_load_order.txt`. The standard Loader automatically loads DMF first; do not add a duplicate `dmf` entry. Keep your other mod entries. If Vortex manages this file, ensure `LanternLoadout` remains listed after future deployments.
4. Enable the Loader using its `toggle_darktide_mods.bat`, then restart the game. Game updates can disable the Loader; follow its update instructions to re-enable it.
5. Any game language works for talents, the Stimm Lab and blessings: they are matched by the game's own IDs, icons and positions. Weapon and perk names on Gameslantern are English, so in another language weapons may not match by name; the Equipment tab then lets you pick one of your weapons with **<** / **>**, and perk crafting needs English.
6. In the Mourningstar, select the loadout you want to overwrite in Inventory, then **close Inventory** to commit any pending edits. Close Hadron and Mastery too. Press **Numpad 4** (Num Lock may affect the binding on some keyboards).

Automatic download uses Windows' built-in `C:\Windows\System32\curl.exe` (Windows 10 1803 and later), started detached so the game never waits on it. If curl is missing or blocked, the mod falls back to a hidden `powershell.exe` .NET HTTP helper automatically. Either way it only performs one HTTPS GET of the public build page, accepts only HTTPS redirects that stay on the same `darktide.gameslantern.com/builds/<id>` page, limits pages to 4 MB, never receives Darktide credentials, and removes its temporary files afterwards. Downloaded HTML is parsed as data and never executed. If both helpers are blocked or the site rejects the request, use the saved-page fallback below. Automatic download on Proton is not available in this release; use `/ll_file`.

## Using it

The window has a navigation rail on the left in three groups: **Build** (Overview, Equipment, Talents, Crafting, Notes), **Library** (Browse, Favourites, My Builds, History, Loadouts) and **Tools** (Mastery), with counts and a **!** where something needs a look. Above the build views, a build card shows the name, an OLD PATCH / AUTHOR UPDATED chip and a step tracker (Import → Review → Approve → Apply). The footer shows the status with its kind (READY, ACTION NEEDED, WORKING, ERROR, INFO) and the Review, Approve spend and Apply buttons.

1. **Import.** Copy a build link and press **Numpad 4**: the link is detected on your clipboard and downloaded. You can also paste into the link field and press **Enter**, click **Paste** (imports straight away), or type `/ll <link>` in chat. Importing only downloads and reads the public page.
2. **Review** runs by itself after the download (turn off in Mod Options if you prefer to click **Review**). It checks the character class, available talent points, prerequisites, owned weapon marks, current equipment, prices, mastery unlocks, blessings, and resource balances. If the build is for another class, or Inventory is open, the status bar says what to do and the build stays loaded.
3. **Overview** shows a readiness checklist (class, target loadout, talents, melee, ranged, crafting, patch) and exactly what Apply will do. Choose **Talents + weapons** or **Weapons only** here; weapons-only keeps your talents and is the way to use a build whose tree no longer fits the current patch.
4. **Equipment**: switch between Melee and Ranged. One table compares your current weapon, the owned weapon that will be equipped, and what the build wants, row by row. Stat rows show bars (the white tick is the build's value) and the difference from the build; perk and blessing rows show MATCH, TIER III > IV or DIFFERENT; the summary line underneath sums it up. **<** / **>** cycle through owned matches: exact marks first, then other marks of the same family (labelled **SAME FAMILY**). **Keep current weapon** leaves that slot alone. Changes re-review automatically after a moment.
5. **Talents**: the tree is drawn to scale. Gold nodes will be selected, teal nodes are selected now and will be removed. Hover a node for its name. If any talent doesn't fit your current tree, the rail shows a **!** next to Talents and the tab lists the problems; nothing is ever silently dropped or guessed.
6. **Notes** lists everything worth knowing: same-family substitutes, missing weapons, old-patch builds, curios you don't own, Stimm Lab problems, mastery locks. **Browse** lists Gameslantern's builds for your class (Most relevant, Most liked, Most viewed, Recently updated; switch class with < >), 12 per page with author, likes, weapons and patch. Click one to open a preview of the build (its talent tree or the author's description, both weapons with perks, blessings and stats, curios and Stimm Lab); **Use this build** imports it, **Open page** shows the Gameslantern page in the Steam overlay, **Back** returns to the list. On Browse, type in the link field and press Enter to search (e.g. "plasma", "havoc 40"), and filter with the drop-downs at the bottom: melee and ranged weapon type (**<** / **>** also step through them), keystone, ability, blitz, aura, role, difficulty and guide/video (**Clear filters** resets them). The first column shows whether you own a build's weapons: READY when you own both, NEED 1 / NEED 2 otherwise (pointing at the build names the missing ones; English game language only). Browse opens on the class of the character you play, also after switching characters; point at a build and a box next to it shows its keystone, ability, blitz, aura and roles; **Fav** keeps a build in **Favourites** (its own entry in the rail; also from the build card's **Favourite**). **My Builds** keeps your own builds: **Save current loadout** stores the selected loadout (talents, Stimm Lab, weapons with perks and blessings, curios; type a name in the link field first to name it), click one to load it (review and Apply as usual), **Copy a player's build** lists everyone in your session or the Mourningstar and saves the build of the one you pick, **Copy code** puts a share code on the clipboard, and pasting a code into the link field (or **Import code**) imports a friend's build. **Loadouts** shows every loadout of your character, the build Lantern Loadout put on it and whether its author has changed it since; click one to import its build again; **Update all** goes through every loadout whose build changed (it selects each, imports the new version and reviews it; you confirm Apply each time). Apply always updates the loadout selected in Inventory, so select the loadout there first to update a different one. **Copy report** on Notes (or `/ll_report`) puts a bug report on the clipboard without account IDs. **History** lists your last 15 imports (and where you applied them); click one to import it again. **Check applied builds for updates** re-reads the builds you applied and marks the ones the author changed since; importing one shows what changed (talents, Stimm Lab, weapons, perks/blessings, curios) on Overview. **New loadout** on Overview creates a copy of the selected loadout and applies the build there instead. With a controller: LB/RB switch tabs, LT/RT switch pieces, A does the next step, X pastes a copied link, Y matches perks and blessings.
7. **Crafting**: press **Match perks & blessings** to plan the build's exact refines and blessings (perks at IV, blessings at the tier the page describes), approve the cost, then confirm Apply. To pick tiers yourself instead, click the "Build wants" perk/blessing rows on the Equipment tab once crafting is planned (they cycle `? -> I -> II -> III -> IV -> ?`). Enabling **Crafting planning** in Mod Options plans crafting on every review, including empowering and consecration. On the Crafting tab, click rows to include or exclude each operation; rows you can't afford start unticked.
8. **Approve spend** (only shown when crafting is selected) asks you to approve that exact itemized quote. This spends nothing. Changing the quote, weapons, tiers or review clears the approval. Having enough resources never counts as approval.
9. **Apply to loadout N** asks for a separate confirmation naming the loadout, equipment changes, talents, and crafting total. Only after confirming does the mod save a snapshot and start requests. It never creates a new loadout.

Requests run sequentially. Before each crafting request, the mod rechecks the selected slot, item ownership/fingerprint, mastery/blessing availability, current prices, and available resources. A changed cost requires a new review and new consent. Results and deductions are checked against freshly fetched inventory and wallets; unexpected deductions stop subsequent requests. Equipment and talents are checked against the backend profile before updating the preset. The updated preset is checked in memory and a normal game save is queued; completion does not claim that disk persistence has been verified. Failure stops subsequent steps and reports completed steps. It does not claim an atomic rollback.

Missing balances, failed price refreshes, or empty mastery responses never authorize crafting. Free equipment/talent application can still proceed after review. Disabling the mod stops subsequent requests; an already submitted request can still complete. Wallet verification also stops if another source changes the same resource balance during a craft, so inspect the actual wallet before retrying.

If a request remains unresolved for 90 seconds, the GUI marks the result uncertain and keeps actions locked until it settles. Do not retry a spend while its result is unknown. Inspect Hadron and the journal after the request settles; the mod does not automatically retry rejected or uncertain operations.

## What is supported, and what is limited

| Area | Implemented behavior / practical fallback |
|---|---|
| Weapons | Searches owned inventory for the same weapon family, enforcing character/class and equipment-slot restrictions. Exact family/pattern/mark matches come first, followed by other family members ranked by stat distance, perks, and blessings. Family identities use whole site category/native lore names, with a complete family+pattern comparison as a fallback; overlapping words alone never match. Offers manual choice. Missing families remain equipped; no purchase is attempted.  With **Match perks & blessings**, a weapon whose family you don\'t own at all is bought at Brunt\'s Armoury (grey) as part of the approved spending, then equipped. |
| Mark changes | Other owned marks of the same family can substitute for the requested mark. **Match perks & blessings** switches the owned weapon to the build's mark when that mark is in the weapon's pattern and unlocked by weapon mastery, using the same free request as Inventory's Marks screen (`MasteryService.switch_mark`). It runs before crafting, is verified against a fresh inventory read, and Restore switches it back. Locked marks and marks from another pattern are reported and the owned mark is kept. Without Match, the owned mark is kept. |
| Stat distribution | Compared and previewed. Individual bars and weapon potential cannot be reassigned by this mod. Look for an owned weapon with the desired distribution. |
| Empowerment | Uses current mastery caps and the game's own fixed-allocation preview to propose the earliest power level that minimizes total stat difference. Costs come from the native recipe. It can improve stats but cannot guarantee the imported distribution. Actual server power is verified afterwards. |
| Rarity / consecration | Proposes **one rarity step per review** when the requested quality is higher. Consecration can add random properties. Further steps and replacements need a new review/confirmation; the mod does not pre-authorize unknown random results. |
| Perk refinement | Match plans tier IV (build pages are written for maxed perks); otherwise explicitly chosen tiers. Uses current weapon metadata and mastery rank limits. Higher existing tiers are retained. Unknown/ambiguous perk descriptions are omitted with a warning. No random perk reroll is requested. |
| Blessings | Match reads the tier from the page's blessing description (falls back to IV with a note when it can't be read). Only tiers already in your Blessing Library (`seen`) are crafted; a blessing your weapon already has needs no unlock. No unlocking, mastery-point purchases, extraction, or sacrifice. |
| Main talents | Resolves current node identities, prerequisites, group thresholds, exclusive choices, and point budget. Icon-less minor nodes require a name and position match supported by multiple independent anchors. All imported prerequisites must be present and valid; missing branch choices are not guessed. Unsupported multi-rank nodes block talent import. |
| Outdated builds | The page's patch name and "Old patch" flag are shown. Old builds are re-checked against your current tree: if every node still exists and the path is valid they import normally; otherwise talent import is blocked (use **Weapons only**). Nothing is guessed. |
| Hive Scum Stimm Lab | Imported with the talents (Talents + weapons mode). Picks are resolved by the game's talent IDs and checked against your current Stimm Lab tree and expertise points; if they don't fit, your current Stimm Lab is kept. Snapshots include it for Restore. |
| Curios | Each build curio is matched to a distinct owned curio with the same blessing, preferring the most matching perks. Equipped in the three curio slots; Keep current per curio, or turn curio import off in Mod Options. Curios are never bought or crafted. |
| Private / deleted builds | Not accessible without login. No login/authentication or access-control bypass is attempted. Export/save a public page or use an accessible build. |
| Transactions | Ordinary client services and native recipes, subject to server authorization. There is no official stable mod API or guaranteed cross-operation transaction. The mod stops and reports partial results instead of forging success. |

Weapon ranking uses current stats, not hypothetical fully upgraded weapons. A low-power weapon with better ultimate potential can therefore rank behind a closer current weapon; review the alternatives before spending. No purchase, dismantle, sale, sacrifice, blessing extraction, premium-currency operation, or character deletion is implemented. These actions require separate approval in the normal game UI.

## Snapshots and restoration

Before any mutation the mod writes and rereads a unique snapshot under:

```text
%APPDATA%\Fatshark\Darktide\LanternLoadout_snapshot_<character>_<time>_<nonce>.json
```

The file contains the original preset metadata, original two weapon IDs, all selected talent nodes, character ID, slot ID, and talent version. A neighboring `.journal.json` records the confirmed quote and pending/completed operations. A `LanternLoadout_latest_<character>.txt` file points to the latest snapshot; DMF settings also retain its path. Snapshots are never deleted automatically.

**Restore snapshot...** targets the latest snapshot for the current character. Select that snapshot's original loadout slot first, then close Inventory. Restore requires explicit confirmation, validates weapon ownership and the current talent version/budget, restores the two weapon selections (switching back any weapon mark an import changed) plus main/specialization talents, and verifies the result. Curios, cosmetics, and other equipment remain untouched because importing does not change them. If a saved weapon is missing or the talent tree version changed, the automatic restore stops; inspect the snapshot and restore manually through Inventory.

**Snapshots cannot refund currency/materials, undo consecration, reverse empowerment, or undo perk/blessing changes.** A weapon ID can still refer to a permanently modified weapon. Preserve snapshot files for troubleshooting partial failures.

## Commands and settings

| Setting / command | Default / purpose |
|---|---|
| Open importer key | Numpad 4; configurable through DMF Mod Options. Ignored while you're typing in the link field |
| Import a copied build link when the window opens | On. Each copied link is tried once automatically; nothing in the game changes |
| Review automatically after importing | On. Read-only comparison with inventory and talent tree |
| Crafting planning | Off. Match perks & blessings plans perk/blessing crafting without it; enabling it plans crafting (including empowering and consecration) on every review. Spending always needs explicit per-quote approval |
| Open weapon mastery list key | Numpad 5; opens the window on the Mastery tab (press again to close) |
| Check applied builds for updates after login | On. Once per session, shortly after you reach the Mourningstar; tells you only when an author changed a build |
| Show what Match would cost on Overview | On. After each review, works out in the background (no spending) what Match perks & blessings would do and cost |
| Name loadouts after the build | On. Needs the optional LoadoutNames (by ItsAlxl) mod: after Apply, the loadout gets the build's name. A name you typed yourself is never replaced |
| Stat difference weight | 1, range 0–5; increases/decreases the influence of percentage differences when ranking weapons |
| `/ll` | Open/close the window |
| `/ll <link>` | Open the window and import that build (any of the link formats above) |
| `/ll_selftest` | Read-only check of what the window needs from the game (one chat line per check) |
| `/ll_mastery` | Open the Mastery tab (pick weapon families to max) |
| `/ll_report` | Copy a bug report (versions, build link, review, last apply; no account IDs or user folder) to the clipboard |
| `/ll_file <absolute-path>` | Read a saved Gameslantern `.html` page as data; never execute downloaded Lua/code |

While Gameslantern lets only web browsers in (a Cloudflare check; the mod doesn't try to pass it), a blocked download opens the build in your default browser instead, and for the next 30 minutes imports go there directly. Press Ctrl+S on the build page and pick "Webpage, HTML only" once (one small file, saved instantly; "Webpage, Complete" also downloads every image and can take a minute; the browser remembers the choice). While the window is open, the mod checks your Downloads folder every 2 seconds for a build page saved since its last look and imports it (the page's canonical link identifies the build, so History, favorites and update checks work as for a download). After the mod opens the browser, Downloads is also watched for 10 minutes with the window closed; a page found then waits for the window, with a notification. The block is remembered between game sessions. Pages that were already in Downloads when the game started are never picked up, and files are only read, never moved or deleted. On Browse, Open website opens the class's builds on Gameslantern. A saved page elsewhere can still be imported by pasting its path (Explorer: Ctrl+Shift+C) into the link field, or with `/ll_file "C:\Users\YourName\Desktop\Veteran build.html"`. Saved pages go through the same validation and consent gates.

To uninstall, remove the `LanternLoadout` line from the load order, restart Darktide, and remove this mod's folder. Keep your snapshot files. No synced project reference files are required.

## Source layout and testing

- `core.lua`: page parser, entity matching, talent validation, inventory scoring, resource totals.
- `adapter.lua`: verified game APIs, current metadata, native recipes, backend verification, preset saving.
- `transaction.lua`: exact-quote consent checks, snapshots, sequential requests, failure journal.
- `fetch.lua` / `storage.lua`: bounded Windows HTTPS helper (curl.exe, PowerShell fallback) and local snapshot persistence.
- `LanternLoadout.lua`: import flow (clipboard, auto-review, debounced re-review), separate confirmation dialogs, state and progress.
- `view.lua` / `view_definitions.lua`: native GUI (rect/text/hotspot passes only; no extra packages), tabs, step tracker and talent graph.
- `tests/`: offline LuaJIT tests. Development only: install Python and `lupa`, then run `python tests/run_tests.py` from this directory. `tests/test_fetch.py` performs real public downloads; `tests/test_corpus.py` checks saved build pages against a local copy of the game's talent trees. See [TESTING.md](TESTING.md).

- `scripts/mods/AutoMaxMastery/`: the included Auto Max Mastery (registered by `LanternLoadout.mod` under its own name, so it has its own Mod Options section). Its tests are in `tests/amm/`.
- `tools/build_release.py`: builds `dist/LanternLoadout-<version>.zip` for Nexus Mods / Vortex (runtime files only) after running the tests and checking versions, script references and the Vortex install layout. `nexus/` holds the Nexus page text and the upload checklist.

This is independent original mod source. It calls game-owned scripts at runtime; it does not redistribute the game scripts or another mod's implementation. See [RESEARCH.md](RESEARCH.md) for sources and verified signatures.
