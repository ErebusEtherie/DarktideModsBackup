# Changelog

All notable changes to Lantern Loadout. Versions follow [semantic versioning](https://semver.org/).

## [2.4.2] - 2026-11-13

- **Instant saves:** the window now says to save the page as "Webpage, HTML only". That's one small file, saved at once, while "Webpage, Complete" also downloads every image and can take a minute. Browsers remember the choice.
- A page still being saved (`.crdownload`, `.part`) is no longer picked up half-written. It loads once the save finishes.

## [2.4.1] - 2026-11-13

- **Save now, load later:** after the mod opened a build in your browser, your Downloads folder is watched for 10 minutes even with the window closed. A notification tells you when the page is in, and it loads when you open the window (nothing changes mid-game).
- **The block is remembered between game sessions** (for its 30 minutes), so the first import after a restart goes straight to the browser instead of failing first.
- **No surprise imports:** each game session starts with a fresh look at Downloads, so pages saved while the game was closed don't load when you open the window. Paste their path instead.

## [2.4.0] - 2026-11-13

- **Imports work again while Gameslantern lets only web browsers in.** When a download is blocked, the build opens in your browser. Press Ctrl+S there and it loads in the window by itself: while the window is open, the mod looks in your Downloads folder for a newly saved build page. No paths to copy. Pages already in Downloads are ignored, and files are only read.
- For 30 minutes after a block, imports, Update all and previews go straight to the browser instead of failing first.
- **Browse:** while the list is blocked, Refresh becomes **Open website**, which opens your class's builds on Gameslantern. Favourites still work.
- A link copied from the browser doesn't open a second tab: the window just asks you to press Ctrl+S on the page you have open.
- Update checks pause while blocked, with a note, instead of reporting every build as unreadable.

## [2.3.0] - 2026-11-13

- **Import a saved build page from the window.** While Gameslantern's bot check blocks downloads: save the build page in your browser (Ctrl+S), select the saved file and press Ctrl+Shift+C (Copy as path), then open the window (a copied path imports by itself, like a copied link) or press Paste. You can also type the path in the link field. The page's own link says which build it is, so History, favorites and update checks work as for a downloaded build. `/ll_file` uses the same import.

## [2.2.2] - 2026-11-13

- **Clear message when Gameslantern's bot check blocks downloads.** Gameslantern now puts a Cloudflare browser check in front of the site. The mod's downloads can't pass it, which showed up as "refused access (403)... private builds". The mod now recognises the check and tells you to save the build page in your browser and import it with `/ll_file <path>`. Browse shows a matching message.

## [2.2.1] - 2026-10-25

- **Copy anyone's build from a list.** The teammate buttons in My Builds are now one **Copy a player's build** drop-down that lists every other player in your session or the Mourningstar (name and class, sorted by name; with more players than fit, the last row turns the page). Picking one saves their build to My Builds.

## [2.2.0] - 2026-10-25

- **Copy a teammate's build.** My Builds shows a **Copy <name> (class)** button for each human player in your session (lobby, Mourningstar or mission). One click saves their build to My Builds: talents with their exact picks, Stimm Lab, weapons with perks and blessings, and curios, read from what the game already sends to every player. It's marked "from <name>" and works like any saved build: load and review it, Apply it, or share it as a code.

## [2.1.0] - 2026-10-24

- **Shopping list** at the top of Notes: what the reviewed build still needs (weapons you don't own with their shop price when known, curios you don't own, weapon mastery, and what Match would craft with its cost).
- **Tier picker**: clicking a "Build wants" perk or blessing on Equipment opens Any / I / II / III / IV on that row (the current tier is highlighted) instead of stepping through tiers.
- **Most expensive step** is flagged in the Crafting list, so you know which one to untick to save the most.
- **Similar builds** in the preview: opens Browse filtered by the build's keystone and weapon types.
- **Window size** option (70-100%) in Mod Options: draws the window smaller so more of the game stays visible.
- **/ll_selftest**: a read-only check of everything the window needs from the game, one chat line per check (nothing is bought, crafted, saved or applied). Useful for bug reports.
- The update notice after login now says where to go: Loadouts > Update all.

## [2.0.0] - 2026-10-24

- **My Builds.** A new Library entry for your own builds: **Save current loadout** stores the selected loadout (talents by their exact node, Stimm Lab, weapons with perks and blessings, curios), named after the build on it or what you type in the link field. Click a saved build to load it; it goes through the usual review, approval and Apply. **Copy code** puts a share code (LLB1...) on the clipboard; paste a code into the link field or press **Import code** to get a friend's build (codes are checked field by field; weapons are matched to your own).
- **Update all** on the Loadouts tab: goes through every loadout whose build changed, one after another. It selects the loadout, imports the new version and reviews it; you confirm Apply, and the next one follows. A failed Apply ends the run.
- **Browse remembers** its sort order and filters between sessions (the class still follows your character).
- **Ready only** on Browse hides builds whose weapons you don't own (on the page shown).
- **Compare with your loadout** in the preview: talents you'd gain or lose are coloured in the tree, and the bottom line says e.g. "vs your loadout: 12 new talents, 9 removed, 18 kept | melee same | ranged different".
- **Confirmations inside the window**: Apply and spending approvals open a dialog in the window instead of the game's popup; the rest of the window ignores clicks meanwhile, Esc cancels.
- **Talent descriptions** in the tree's hover card (the game's own text).
- **Mouse wheel** turns pages in Browse, History, My Builds, Notes and the description.

## [1.13.1] - 2026-10-14

- **Drag the zoomed talent tree.** When zoomed in, click inside the tree and drag to move around (Talents tab and Browse preview).

## [1.13.0] - 2026-10-14

- **Zoom the talent tree with the mouse wheel** (Talents tab and Browse preview): up to 4x, around the talent you point at (or the middle). Talents outside the tree area are hidden while zoomed; zoom resets for each new build.

## [1.12.0] - 2026-10-14

- **Straight talent links.** Talents are connected by straight lines from parent to child, like the game's talent screen, instead of right-angle steps (faint for unpicked links, gold along the build's path).
- **Hover card on talents.** Pointing at a talent shows a small card next to it with its name and whether this build picks it (or removes it), in the Talents tab and the Browse preview.

## [1.11.2] - 2026-10-14

- **Cleaner talent trees.** No more boxes behind the icons: picked talents get the game's own selected frame in gold (teal for talents that will be removed, white on hover), unpicked ones are dimmed and greyed, stat nodes are the game's small round nodes, and links are thin with the build's path in gold.

## [1.11.1] - 2026-10-14

- **Build Tracker support.** With the new Build Tracker mod installed, the Loadouts tab shows how the build on each loadout did in your missions (missions played, win rate, downs per mission). Lantern Loadout works the same without it.

## [1.11.0] - 2026-10-14

- **Talent icons in the trees.** The Talents tab and the Browse preview draw each talent with the game's own icon (keystones, abilities, blitz, auras and regular talents, in their in-game frames and colours); picked talents are bright, the rest dimmed, and a coloured ring still shows gold = will be selected, teal = will be removed. Small stat nodes stay as squares.

## [1.10.2] - 2026-10-12

- **Fixed: Apply stopped after crafting on a weapon below 500 Expertise** (it showed "table: 000..."). Hadron works out the crafting price itself, and it depends on the weapon's level, so it can differ from the quote. The check after each craft wanted the exact quoted amount; now a charge up to the approved amount is accepted, and a higher charge still stops everything after it (naming the amounts). If a perk or blessing comes out at a lower tier than requested, the message says so and suggests Empowering the weapon.

## [1.10.1] - 2026-10-12

- **Fixed: a stopped Apply could only say "table: 000000..."** instead of the reason. The game wraps errors raised during a request in a table; their message is now shown, together with the step it stopped at (for example the crafting step), and also written to the game log for bug reports.

## [1.10.0] - 2026-10-12

- **More Browse filters.** A second row of drop-downs filters Gameslantern's list by **keystone, ability, blitz and aura** (only your class's), **role** (e.g. Anti-Elite, Support), **difficulty** (Sedition+ up to Auric) and **guide / video / streamer**. They combine with the weapon filters, search and sort orders; **Clear filters** resets them all. Example: Veteran builds with a written guide: 7 pages instead of 20.
- **See which builds you can use right away.** A new first column on Browse and Favourites shows **READY** when you own both of a build's weapons (the same weapon, or another mark of it), or **NEED 1** / **NEED 2**; pointing at the build names the weapons you're missing. Your weapons are read once each time the window opens. Gameslantern's weapon names are English, so other game languages don't show these marks.

## [1.9.1] - 2026-10-12

- **Weapon filters are drop-down lists.** The Melee and Ranged buttons on Browse open a list of the weapon types your class can use ("Any" first, the current one highlighted); pick one to filter, or click elsewhere or press Esc to close it. The < > arrows still step through the list.

## [1.9.0] - 2026-10-12

- **Weapon filters on Browse.** At the bottom of Browse, pick a melee and/or a ranged weapon type with **<** / **>** (only the types your class can use, from Gameslantern's own filter) to list only builds that use it; the middle button clears it. Works together with search and the sort orders. Example: Veteran with Plasma Gun lists 5 pages instead of 20.
- **Browse follows your character.** After switching to another character, Browse (and Favourites) open on that character's class instead of the class you looked at before. A class you pick with < > stays while you play the same character.

## [1.8.3] - 2026-10-11

- **No more console window.** The download helper is now started directly through Windows with no window at all (using LuaJIT's FFI, which the mod loader provides), instead of through cmd, which left a console window open while it ran. Starting it takes about 5 ms and still only happens while the game is loading, so nothing gets laggy. The PowerShell fallback starts hidden the same way. Without FFI the old start is used.

## [1.8.2] - 2026-10-10

- The window background (header, menu, content area and status bar) is slightly see-through, so the game shows behind it; cards, rows and buttons stay solid. The dimming behind the window is lighter too.

## [1.8.1] - 2026-10-10

- **Fixed: Apply stopped with "The same item cannot be equipped in more than one slot"** when one of the build's curios was already equipped in a curio slot that keeps its curio (for example because you don't own the build's third curio). That slot now gets the curio the build's pick replaces (shown as FROM CURIO N on Equipment and in Notes), and a curio you chose to keep is never picked for another slot. Apply also checks the final loadout before anything is crafted or bought, so it can no longer stop halfway for this reason.
- Server errors now show what the server said instead of a Lua traceback, and long status messages are cut to fit the footer, with the full text on Notes.

## [1.8.0] - 2026-10-10

- **New window layout** (from the 1.8 interface design). A navigation rail on the left replaces the tab row: **Build** (Overview, Equipment, Talents, Crafting, Notes), **Library** (Browse, Favourites, History, Loadouts) and **Tools** (Mastery), with counts (notes, crafting steps, favourites, history) and a **!** on Talents when the tree is blocked. **Favourites** has its own entry. Above the build views, a build card shows the name, OLD PATCH / AUTHOR UPDATED chips and the step tracker (Import, Review, Approve, Apply; done in green, the current step in gold). The footer shows the status with its kind (READY, ACTION NEEDED, WORKING, ERROR, INFO) next to Review, Approve spend and Apply; Review moves next to Apply when nothing needs approving.
- Every view re-laid out: Overview has a readiness count, the apply mode as one segmented control, "What Apply will do" for the target loadout and the mastery card in its own box, with the Match cost under the Match button. Crafting shows your balances as tiles, the quote total, each operation with its weapon in its own column, and whether the spend is approved. Browse has a search box (with Clear), column headings, and the build details appear in a box next to the row you point at instead of the bottom line. Mastery has column headings and the run summary in a card with Preview and Max mastery.
- Retuned colours (gold only for the main action and the current selection), slightly rounded corners and 1 px outlines, and larger minimum text sizes. The talent tree and the preview tree each have their own area.
- Clicking an entry in the rail (or LB/RB) while a build preview is open closes the preview.

## [1.7.2] - 2026-10-10

- **Fixed: the talent tree was missing in the build preview.** The preview opens while the build is still downloading, and the tree was not built again once it arrived.
- **Fixed: a divider line ran through the preview's details line and the weapon text**; both now start below it.

## [1.7.1] - 2026-10-10

- **Build description in the preview.** The Browse preview has a Talents / Description switch: Description shows the author's guide text from the build page (paragraphs and lists kept, formatting and images removed), with pages for long guides. 42 of 58 test pages have one; builds without a description say so.

## [1.7.0] - 2026-10-10

- **Build preview before importing.** Clicking a build in Browse now opens a preview inside the window instead of importing it: the build's talent tree (drawn like the Talents tab, picked talents in gold, names on hover; works for any class), both weapons with rarity, blessings, perks and stat bars, the curios and the Stimm Lab picks, plus author, patch and likes. **Use this build** imports it (then the usual review), **Open page** shows the Gameslantern page in the Steam overlay, **Back** or Esc returns to the list. Nothing is imported or added to History until you confirm.

## [1.6.4] - 2026-10-09

- **Fixed the ~30 seconds of stutter after selecting a build.** Starting a background process from inside Darktide freezes the game for about 3.4 s (visible in the game log), and every download started one: the import, every Browse page, and each build of the automatic update check (about ten in a row). Now one small download helper is started while the game is loading (startup and loading screens) and handles every download from a queue; starting a download takes under a millisecond. It exits after an hour without requests or when the mod unloads.
- **Fixed: Favourites could not be switched off** while a list page was still loading; the choice was ignored. Sort, class and search choices now always apply (and leave Favourites), and the list reloads with them as soon as the current page has arrived.
- Melk's random-weapon offers are skipped before the game is asked about them (no more error lines in the game log).

## [1.6.3] - 2026-10-09

- **Fixed multi-second freezes after importing or changing a weapon** (seen in the game log as 3.4 s stalls with a large inventory). Perk and blessing texts are rendered once and cached (many items share them), each curio is described once per review instead of once per build curio, the Match preview reuses the review's inventory and skips curios and shops, weapons of a family you don't own are described only when you look at them, and Melk's random-weapon offers are skipped (they made the game log errors). On a 600-weapon/300-curio test inventory a review plus Match preview went from about 4,800 rendered perk texts and 600 stat calculations to 45 and 62.

## [1.6.2] - 2026-10-09

- **/ll_perf** chat command: times the window's work per frame in the game (update, each tab, drawing, game lookups) and prints the slowest parts every 3 seconds, to track down slowness on a specific PC. Off until you run it.
- Shop offers are described once per review instead of once per weapon slot.

## [1.6.1] - 2026-10-09

- **Faster window, no more lag when switching tabs.** DMF hands out a full copy of a table setting on every read; the History, Loadouts and Favourites lists (and Auto Max Mastery's saved run, which the Mastery tab looked at once per row, four times a second) are now read once and kept in memory. Only the visible tab is built, hidden widgets are no longer drawn, and reviews describe a weapon's stat bars and perks only when it is the build's weapon, caching weapons that haven't changed.

## [1.6.0] - 2026-10-09

- **Better rolls from the shops.** Every review also reads Brunt's Armoury's current offers and Melk's Requisitorium. A copy of the build's weapon whose stat bars are closer to the build than the one you'd equip shows up as an extra choice on the Equipment tab (with < >) with its price, and Notes mentions it. Picking it plans the purchase (Dockets or Melk's currency) in the normal spending approval; the offer and price are checked again right before buying, and the weapon is equipped with the apply. Nothing is ever bought without being picked and approved.
- **Match preview.** After each review, Lantern Loadout works out in the background (read-only) what Match perks & blessings would do: purchases, mark changes, refines, blessings, blessing unlocks with mastery points, the total cost and anything not possible yet. Shown on Overview; can be turned off in Mod Options.
- **Talents only.** Third mode next to Talents + weapons and Weapons only: applies the build's talents and Stimm Lab and keeps all weapons and curios.
- **Automatic update check.** Once per session, about 20 seconds after you reach the Mourningstar, the builds on your loadouts are checked quietly; you only hear about it when an author changed one. Mod Options can turn it off.
- **Browse: search, favourites, preview.** Type in the link field on Browse and press Enter to search Gameslantern (letters, digits and spaces). Fav keeps a build in Favourites (per class, up to 100), also from the build card. Point at a build to see its keystone, ability, blitz, aura and roles.

## [1.5.0] - 2026-10-09

- **Browse tab.** Gameslantern's build list for your class right in the game: Most relevant, Most liked, Most viewed or Recently updated, any class with < >, 12 builds per page with author, likes, weapons and patch (old-patch builds are marked). Click a build to import and review it. It uses the same public list Gameslantern's builds page loads; only list addresses built from a known class and sort are fetched.
- **Loadouts tab.** Every loadout of your character with the build Lantern Loadout applied to it, when, and whether the author changed it since (newer imports and "Check builds for updates" both count). Click a loadout to import its build again. Apply updates the loadout selected in Inventory; if you open another loadout's build, Overview tells you to select that loadout first. Builds applied before 1.5.0 are shown by position.
- Tabs are narrower so all nine fit.
- Fixed: a JSON list containing null shifted later entries (new reader).

## [1.4.3] - 2026-10-08

- **Fixed: Skitarii weapons at maximum mastery showed blessing tier IV as locked by mastery.** Hadron only checks which blessing tiers were bought with mastery points; the older milestone rule Lantern Loadout also used reports low tiers for Skitarii weapons. Blessings now follow Hadron's rule; the milestone rule stays for perks only.

## [1.4.2] - 2026-10-08

- **Fixed: blessings not applied although weapon mastery is maxed** (reported on Skitarii). In the current game a blessing tier must be bought with the weapon's mastery points (Mastery > Blessings) before Hadron can apply it; maxing mastery and claiming rewards doesn't buy it. Match now plans that unlock with your unspent mastery points right before the blessing swap (lower missing tiers first). It is listed in the spending approval with its point cost, ticked together with its blessing swap, and the Blessing Library is read again afterwards before anything is crafted. If the points don't cover it or a tier isn't open yet, Notes says exactly why.
- Blessing availability now follows Hadron's own rule (only tiers marked as not bought block a blessing), instead of requiring an explicit entry.

## [1.4.1] - 2026-10-07

- **Mastery list works without extra steps.** An old Auto Max Mastery run only blocks other families while it still holds bought weapons or an unsettled request; a stopped run with nothing left no longer gets in the way. When one does, the Mastery tab names it and offers **Resume unfinished run** and **Forget run** (the weapons stay in your inventory) instead of an error in chat. Brunt's Armoury doesn't need to be open.
- **Realistic estimates.** Each family shows a typical cost (middle weapon rolls), e.g. "About 33 weapons, 300,000 Dockets", plus the most it can cost, capped at your Auto Max Mastery run limits, instead of a range from the luckiest to the unluckiest possible rolls.

## [1.4.0] - 2026-10-07

- **Mastery list.** New **Mastery** tab, opened with **Numpad 5** (rebindable) or `/ll_mastery`: all weapon families of your class with mastery level and XP left. Tick families, **Preview costs** reads an estimate for each (no spending), and **Max mastery** maxes them one after another after a single confirmation that lists per-family and total estimates and the per-run limits. Each family is a normal Auto Max Mastery run with all its checks; a cost jump above the preview, a refused preview or a stopped run halts the rest of the list. **Stop** pauses after the current request.
- Auto Max Mastery: `max_mastery_for` now returns whether it worked and why not; new read-only `preview_info`, `cancel_preview` (previews only, never runs) and `run_caps` for Lantern Loadout.

## [1.3.0] - 2026-10-07

- **Build updates.** Applying a build remembers a fingerprint of it (talents, Stimm Lab, weapons, perks, blessings, curios). Importing it again shows what the author changed since, on Overview and in the status bar; Review and Apply bring your loadout up to date. History has **Check applied builds for updates**, which re-reads them one at a time and marks the changed ones.
- **LoadoutNames.** With the LoadoutNames mod installed, Apply names the loadout after the build (Mod Options, on by default). Names you typed yourself are never replaced. Loadout names also show in Lantern Loadout ("Loadout 3 (Bleed Zealot)").
- **Copy report.** Notes tab button and `/ll_report`: copies versions, game language, build link, review, crafting steps and the last apply's journal to the clipboard, without account IDs or your Windows user folder.
- Fixed: Notes still said curios are not imported.

## [1.2.0] - 2026-10-07

- **Buy missing weapons.** With Match perks & blessings, a build weapon whose family you don't own is planned as a purchase of that exact weapon from Brunt's Armoury. It is part of the approved spending, Brunt's price is rechecked right before buying, the receipt, inventory and exact Docket deduction are verified, and the new weapon is equipped.
- **Curios.** The build's three curios are matched to distinct owned curios with the same blessing (most matching perks first) and equipped. The Equipment tab has Curio 1–3 pieces with the same comparison table. Keep current per curio, or turn it off in Mod Options.
- **Hive Scum Stimm Lab.** Imported with the talents: resolved by the game's talent IDs, checked against the Stimm Lab tree and your expertise points, bound into the confirmed quote and verified after applying. All seven Hive Scum builds in the test corpus fit the 1.13.1 tree.
- **New loadout.** Creates the next loadout as a copy of the selected one, selects it, and applies the build there, so your current loadout stays untouched (up to the game's 8 loadouts).
- **Other game languages.** Minor talents fall back to their validated position when titles differ (all 49 current-patch corpus builds resolve with no titles at all), blessings also match by their icon, and weapons that don't match by name become manual choices. Overview shows the game language when it isn't English.
- **History tab.** Your last 15 imports with date and the loadout they were applied to; click to import again.
- **Controller.** LB/RB switch tabs; on a controller LT/RT switch pieces, A does the next step, X pastes a copied link, Y matches perks and blessings.

## [1.1.0] - 2026-10-07

- **Auto Max Mastery is now bundled.** It is registered from `LanternLoadout.mod` as its own DMF mod, so its Mod Options, F8/F7 keys, `/amm` commands, Brunt's Armoury panel and any saved run journal keep working unchanged. If the standalone AutoMaxMastery folder is still installed and loads first, the bundled copy steps aside instead of causing a duplicate-mod error.
- **Max mastery from the build.** Match records what only weapon mastery can unlock: a locked mark (with its level), a perk or blessing tier above the unlocked one, or a power cap below the maximum. Overview shows a Mastery row and a **Max mastery** button with Auto Max Mastery's live preview and progress. When the run confirms maximum mastery, the build is planned again so the mark change and higher tiers go through.
- Auto Max Mastery can start a run by weapon family without Brunt's Armoury open: it reads the family's cheapest offer from Brunt's catalogue, then follows the same preview → Start consent, budget caps, journal and per-step checks (`/amm family <pattern>` does the same from chat).
- Perk and blessing crafts above the tier weapon mastery allows are reported as mastery needs instead of failing as "not craftable".
- Apply, spending approval and Match are blocked while an Auto Max Mastery run holds the crafting lock.

## [1.0.0] - 2026-10-06

First public release on Nexus Mods.

- Release packaging for Nexus Mods and Vortex: the archive holds a single `LanternLoadout/` folder with `LanternLoadout.mod` at its top, which is the layout Vortex's Darktide extension installs into `mods/` and adds to `mod_load_order.txt` automatically.
- `tools/build_release.py` builds the release zip from the runtime files only and checks it (tests, versions, Lua syntax, every file the mod loads, and Vortex's install rules) before writing it.
- Author and license set for publication.

## [0.2.2] - 2026-10-05

- **Match perks & blessings also changes the weapon mark.** When the owned weapon is the same family but a different mark (for example an owned Maccabian Mk IV for a Mk V build), Match looks up that weapon's marks the way Inventory's Marks screen does. If weapon mastery has unlocked the build's mark, it plans a free mark change. The change happens first when you apply, then any crafting runs against the weapon in its new mark. The Apply dialog lists it, the result is checked against your inventory, and Restore switches it back. A mark that is still locked (the required mastery level is named) or that belongs to a different pattern is listed in Notes and the weapon keeps its mark. When only a mark change is needed, Match goes straight to the Apply dialog because nothing is spent.

## [0.2.1] - 2026-10-05

- **Match perks & blessings** (Overview, Equipment and Crafting tabs): one click plans exactly the refines and blessings the build wants. Perks are planned at tier IV (build pages are written for maxed perks). Blessing tiers are read from the page: the blessing description on Gameslantern carries that tier's numbers, and the mod compares them with the game's own description for tiers I–IV. You then approve the itemized cost, and the Apply confirmation follows straight after. Nothing is spent or changed without those two confirmations. Empowering and consecration are listed as optional and are never ticked automatically. Blessings that aren't in your Blessing Library at that tier are reported in Notes instead of crafted.
- **Resource balances fixed.** The game lists account wallets before (now stale) per-character wallets, and its own display uses the first entry of each currency. The mod used the last one, so balances showed 0 and every craft looked unaffordable. Balances now match the in-game display and use the game's currency names. Zero-amount costs are no longer listed.
- **Clearer weapon comparison.** The Equipment tab is now one aligned table: rows for each stat, perk and blessing, columns for currently equipped, will equip and build wants. Each stat shows its difference from the build (green within 3%, amber within 10%, red beyond), each perk/blessing shows MATCH, TIER III > IV or DIFFERENT, and a summary line says how close the weapon is and how many crafting steps are planned. The Overview rows show perk and blessing match counts too.
- **Loadouts are shown as "Loadout 3"** (their position in Inventory) instead of the internal ID, which also made the Apply button overflow.
- The link field no longer draws a "98/4096" character counter over long links, uses a smaller font, and empties once a download starts (the loaded link is shown underneath).
- A blessing your weapon already has no longer triggers a "not unlocked" warning.

## [0.2.0] - 2026-10-05

- **Links just work.** Paste a link from anywhere: the browser bar, a Discord message (`<link>`), with or without `https://` or `www.`, with `?utm=...`/`#section` attached, surrounded by other text, or just the build's UUID. The mod rebuilds a clean URL from the build ID, so nothing else from the pasted text is ever used.
- **Clipboard auto-import** when the window opens, **Enter** to import from the link field, **Paste** imports immediately, and `/ll <link>` works from chat.
- **Automatic review** right after the download, and automatic re-review (after a short pause) when you change a weapon choice, perk/blessing tier, or talent mode. No more "Review choice" clicks.
- **Faster, more reliable download:** uses Windows' built-in `curl.exe` (no PowerShell start-up hitch, far fewer antivirus false alarms) with the PowerShell helper as automatic fallback. Errors now say what happened: build not found/private, rate-limited, offline, timeout, TLS/antivirus interference.
- **Parser fixes found by testing 58 live builds across all seven classes:** builds made for an older patch no longer fail to import; Hive Scum Stimm Lab picks are no longer mixed into the main tree (this blocked talent import for every Hive Scum build); the page's patch name and "Old patch" flag, author and title are read.
- **Talent validator fix:** ability modifiers that share their ability's slot (for example Zealot's extra ability charge) were wrongly rejected, blocking talent import for many Zealot, Psyker and Skitarii builds. The validator now mirrors the game's own node rules. All 49 current-patch builds in the test corpus now resolve and validate against the 1.13.1 trees.
- **New interface:** Overview readiness checklist, step tracker (Import → Review → Approve spending → Apply), colour-coded status bar, side-by-side weapon cards with stat bars against the build's targets, a proportional talent tree with node names on hover, and a crafting list with per-row costs.
