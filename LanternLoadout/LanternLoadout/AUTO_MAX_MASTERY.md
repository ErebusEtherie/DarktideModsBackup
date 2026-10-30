# Auto Max Mastery — 1.5.0 (bundled with Lantern Loadout)

Auto Max Mastery ships inside Lantern Loadout and appears as its own entry in Mod Options. You can use it at Brunt's Armoury exactly as below, or from Lantern Loadout: when a build needs a mark, perk tier, blessing tier or power cap that weapon mastery hasn't unlocked yet, Lantern Loadout's Overview shows **Max mastery**. The first press previews (no spending), the second starts the run, and a press during the run pauses it. Runs started this way don't need Brunt's Armoury open; they read the weapon family's cheapest offer from Brunt's catalogue and use the same limits, journal and checks. `/amm family <pattern>` does the same from chat.

**Several families at once:** Press **Numpad 5** (or `/ll_mastery`) to open the **Mastery** tab: every weapon family your class can use, with its mastery level and the XP left. Tick the ones you want (or **Select all not maxed**), press **Preview costs** (reads only) to see an estimated range of weapons, Dockets and Plasteel per family and in total, then **Max mastery**. One confirmation lists everything; the families are then maxed one after another, each as its own Auto Max Mastery run within your per-run limits. If a family's cost jumps above the preview or a run stops, the rest of the list is not started. **Stop** pauses after the current request.

Select a weapon at Brunt's Armoury. The mod buys grey copies, upgrades each once to green, and automatically sacrifices its recorded purchases when their combined XP covers maximum mastery. It spends your existing Ordo Dockets and Plasteel through the game's normal services. Mastery applies to the weapon family, rather than increasing a kept weapon's power.

## Use

1. Set Docket, Plasteel and weapon-count limits in **Mod Options → Auto Max Mastery**.
2. Open **Brunt's Armoury** in the Mourningstar and select the desired weapon card. The panel identifies its family and Mark.
3. Press **F8** or click **Preview selected weapon**. Wait for the read-only preview to show current mastery, remaining XP, account balances, current costs and an estimated range of weapons and spending. Random rolls affect the total; this is not a guaranteed quote.
4. Press **F8 again** or click **Start run** once the preview is ready. A changed selection, changed limits or a preview older than 30 seconds requires a refresh. Start performs fresh account checks before spending. A maxed family or unaffordable next action cannot start.
5. Keep Brunt's open. **Pause run**, F8, or closing Brunt's pauses after the pending request settles. Submitted operations may still complete.
6. To resume, reopen Brunt's on the same character, select the saved family, and preview recovery. Review it and press Start again. Nothing resumes automatically after login or reload.

Defaults are **500,000 Dockets**, **10,000 Plasteel** and **60 weapons**. They are spending ceilings. Set lower caps to limit a run, including zero for a read-only preview.

## Progress and controls

The panel has separate bars for **server-confirmed mastery XP** and **weapons prepared for the remaining XP**. A full preparation bar means ready to sacrifice; success is reported only after the server confirms maximum XP. Level reward claims are shown separately.

The stable preparation, sacrifice and confirmation stages include the current action and server wait time. Weapon counts distinguish purchases, green/grey weapons held, and sacrifices. **Budget remaining** is separate from the last checked **account balance**. A recent event history and complete error details are available through **Full details** or `/amm status`.

Mod Options includes a compact panel, position controls, text/panel scale, optional detailed notifications, and rebindable F8/F7 keys. The panel clamps its position inside the standard UI canvas.

Use **F7**, `/amm focus`, or the game's **Secondary Action** input to focus panel controls. While focused, **Confirm** activates Start/Pause, **Secondary Action** prints details, and **Back** releases focus. Confirm is intercepted while the panel is focused, preventing a simultaneous ordinary Brunt purchase. Native controller behavior still requires live verification.

| Command | Effect |
| --- | --- |
| `/amm` | Preview/start, or pause the current run |
| `/amm pause` or `/amm stop` | Pause after the pending request settles |
| `/amm resume` | Preview/start the saved run with fresh checks |
| `/amm prepare` | Preview/start upgrades of recorded grey weapons only; buys and sacrifices nothing |
| `/amm sacrifice` | Preview/start sacrifice of recorded green weapons, including a partial batch below max mastery |
| `/amm status` | Full status, error and recent event history |
| `/amm focus` | Focus/release panel controls |
| `/amm abandon` | Forget the saved run; all remaining weapons stay in inventory |

Prepare and partial sacrifice require the same two-step preview/start interaction. They never select ordinary inventory weapons. A grey weapon must be prepared before a partial sacrifice. Original run caps and cumulative spending remain fixed when resuming; changing Mod Options does not reset that budget.

## Receipts, recovery and inventory protection

Only unique item IDs acknowledged by this run's purchases are eligible. Existing weapons are excluded. Ownership, family, rarity, favorites and equipment are checked again before upgrades or sacrifices. A conservative upgrade allowance must fit both wallet and budget before each random purchase; actual upgrade costs are checked before consecration. Diamantine and premium currencies are not authorized.

A plain-data journal stores account/character identity, exact acknowledged IDs, spending, and pending operation intent in local DMF settings. It is flushed before each mutation and after its receipt. Recovery checks authoritative inventory and mastery first. A known interrupted upgrade can be reconciled when the same ID is green; a known sacrifice needs all recorded IDs absent and matching XP. Neither is blindly repeated.

An interrupted purchase without a complete receipt cannot resume. The mod never guesses ownership from an inventory difference. Review inventory manually; `/amm abandon` leaves the weapons untouched and permits a new run. An unresolved request keeps the operation lock until it settles or the game exits. Restarting never reverses account operations.

If a budget ends before enough XP is collected, the batch is saved and left intact. You can explicitly preview a partial sacrifice or keep the weapons. Batches contain at most 39 IDs, with fresh checks between batches. Unexpected data or XP discrepancies stop continuation.

## Performance and compatibility

Inventory, wallets and mastery stay fresh for decisions. Catalogue reads are omitted when the next action is an upgrade or verification; purchase prices are fetched fresh before spending. Read checks add no artificial pause. **Fast processing** is enabled by default and caps the pause after each confirmed operation at **0.1 seconds**, including when a previous installation saved a larger request delay. Disable it to use the full configured delay; zero is also supported. Journal data is still flushed before every mutation and after its acknowledgement; redundant saves after read-only checks are omitted. Display models are refreshed at most five times a second. Failed reads have two bounded retries; mutations are never automatically retried.

The mod guards ordinary Brunt purchases and standard StoreService/CraftingService mutations against overlapping automation while running or waiting. Mods that bypass those services and call the backend directly are outside this guard. Avoid running competing crafting/purchasing automations. Panel changes by other mods may need layout adjustments.

English UI and messages are supplied through localization entries; other languages can be added to `AutoMaxMastery_localization.lua`. No translated language is claimed in this release.

## Installation

Installed with Lantern Loadout; nothing extra to do. Requires [Darktide Mod Loader](https://github.com/Darktide-Mod-Framework/Darktide-Mod-Loader) and [Darktide Mod Framework](https://github.com/Darktide-Mod-Framework/Darktide-Mod-Framework).

If you used the standalone **AutoMaxMastery** mod before, remove its folder and its `mod_load_order.txt` line (or disable it in Vortex). Settings and any saved run journal carry over because the bundled copy uses the same mod name. While the standalone copy is still installed and loads first, Lantern Loadout uses it instead of the bundled one.

Uninstalling does not reverse purchases, upgrades or sacrifices.

## Validation

**94 automated tests pass**, including the game's actual Promise implementation with simulated services. All shipped Lua/mod files parse under LuaJIT 2.1 / Lua 5.1. See **VALIDATION.md** for coverage and limits.

Reviewed against the public [Darktide 1.13.1 scripts](https://github.com/Aussiemon/Darktide-Source-Code/tree/7e662fc), dated 1 October 2026, and DMF's current settings interfaces. Relevant purchase, crafting and vendor interfaces are unchanged from 1.13.0. References include the [crafting service](https://github.com/Aussiemon/Darktide-Source-Code/blob/7e662fc/scripts/managers/data_service/services/crafting_service.lua), [Brunt view](https://github.com/Aussiemon/Darktide-Source-Code/blob/7e662fc/scripts/ui/views/credits_goods_vendor_view/credits_goods_vendor_view.lua), and [DMF settings](https://github.com/Darktide-Mod-Framework/Darktide-Mod-Framework/blob/master/dmf/scripts/mods/dmf/modules/core/settings.lua).

**Version 1.4.2 has not been live-game-verified after the changes.** The planned live check was stopped by the user through Computer Use before entering Darktide; no testing purchases, upgrades or sacrifices were performed. Earlier user-session logs show the old version bought and upgraded weapons, which does not verify this release's new UI or recovery.

To reproduce offline checks, install Python and `lupa`, then run `python tests/run_tests.py`. Add `--game-source PATH_TO_DARKTIDE_SOURCE` for the native-Promise integration suite and `--dmf-source PATH_TO_DMF` to exercise the framework's actual localization module. This package contains original mod code and tests, not game scripts or other mods.

## 1.4.1 correction

Fixes the repeated red localization errors in budget, XP and other parameterized messages. DMF's ordinary `localize` method formats its result immediately; this mod needs a raw translated template to format in the caller. Runtime text now uses DMF's `quick_localize` lookup, preserving language fallback and formatting values once. The integration fixture now models immediate formatting and can execute the actual DMF localization source.

The patch is installed on disk. **Restart Darktide to load it.** No account resources, run journal or spending preferences are changed by this patch.

## 1.4.2 speed update

Removes the extra pause between a completed read-only check and its next action. Fast processing limits the remaining operation pause to 0.1 seconds by default. Repeated saves after read-only checks are removed; intent and receipt writes are preserved. No inventory/mastery checks are skipped, budgets are unchanged, and operations remain sequential.

With a simulated 200 ms server response delay, the same three-weapon run took **4.44 seconds**, compared with **11.70 seconds** in 1.4.1 using its previous 0.5-second delay: **62.1% less elapsed time**. Both runs made identical purchases/upgrades/sacrifices, spent the same resources and performed the same account read checks. This is an offline timing comparison; actual improvement depends on the game server, frame rate and local disk.

Restart Darktide if it was running during the update. Fast processing is on by default. Changing processing options takes effect when starting or resuming a run. To reproduce the comparison, supply `--baseline-archive AutoMaxMastery-1.4.1.zip` alongside the existing test-source options.
