# Changelog

0.8.0 - Realms loadout cosmetics

* Select character cosmetics, weapon skins and trinkets in `/rl`. The cross-career setting refreshes the character cosmetic list immediately.
* Keep weapon appearance edits local in both catalog modes. Changing skins preserves base attachments, and restoring a weapon from a preset leaves its shared item definition intact.

0.6.3 - Forge modifier transaction validation

* Share the 99-slot modifier limit between the uncapped forge editor and loadout transaction validation, replacing the conflicting 15-perk/10-trait limits that could block equipment and talent submissions.
* Include the override field, equipment slot and validation stage in rejection reasons. Preserve byte limits, host loadout-change permissions and official/RL profile isolation.
* Add offline regressions for large modifier sets, preset commits and invalid overrides. Live host/client verification is still required.

0.6.1 - Realms in-mission loadout policy

* Replace the client-only in-mission workspace lock with Realms' shared preparation and host-authoritative loadout-change policy. Workspace entry, open views, Storage writes and BD transactions now use the same permission check, without a separate phase-name whitelist or RL setting.
* Follow live permission changes: close the editor through its normal save lifecycle, retire unshipped transactions with their sequence barriers intact, and confirm already accepted updates without forcing a rollback. Cancelled client notifications release their workspace handoff without overwriting the current profile.
* Add Realms policy, workspace lifecycle and host/client revocation regressions; preserve official-profile recovery, the existing network protocol and startup network-lifetime guards.

0.6.0 - network transaction repair

* Guard transaction peer queries and sends with the native network lifetime, fixing a startup/title-screen access violation in `Network.peer_id()`. RPC registration remains available before a session starts.
* Retire transactions and session tokens when the network becomes inactive, including when connection fields briefly remain populated; recreate the session on re-entry. Add cold-start, shutdown and reconnect regressions.
* Fix saved RL loadouts being rejected before submission in preparation: recognize the boolean `loadout_item_data.custom` marker as profile metadata, preserve it for workspace isolation, and retain strict equipment validation.
* Log local submission failures only when the reason changes; normal loading/workspace waits remain debug-only. Building a valid submission again does not imply that native synchronization has committed it.
* Add a combined regression using the actual Storage, catalog and transaction modules to generate, save, select and commit two marked loadouts without overwriting the official baseline or the saved presets.
* Preserve official snapshot validity and generation across recovery: failed or timed-out saves/readbacks cannot certify an old profile as the latest backend data.
* Separate RPC discovery from enabled participation with a host-bound, confirmed handshake (`loadout_transaction_v4`, protocol 3). Disabled guests are not re-enrolled by peer replay; handshake sends can retry after transient failures.
* Capture remote native talent baselines before RL takeover, instead of trusting submitted custom profiles. Scope restoration to the current character and connection, and preserve equipped items during explicit-disable talent cleanup.
* Keep a connected player's trusted talent baseline across protocol resets and rapid disable/re-enable cycles. Actual departure or a replacement native player still invalidates the old baseline.
* Separate official/native loadouts, RL loadouts and workspace handoffs. Official-only players no longer wait for a nonexistent custom transaction; first-time talent-only RL use retains base equipment.
* Make repeated identical submissions idempotent and remove countdown-triggered profile writes. Revalidate live profiles at the start barrier and reopen preparation when finalization becomes invalid.
* Bind submissions and acknowledgements to host/client lifetimes. Workspace pause messages retire pending older submissions before official profile transitions.
* Use Realms connection profile-update APIs, including remote snapshots used by later joiners. Confirm the client profile before publishing its accepted loadout state.
* Normalize equipment into serialized item data and defer catalog publication until the whole transaction commits.
* Synchronize the full 0-99 talent-point range and every host rule revision; preserve Bot updates and local talent restoration ownership.
* Respect Realms' in-mission loadout policy instead of silently accepting requests that are never processed.
* Add executable Lua regression tests for protocol, catalog, rules, workspace transitions and preparation barriers. These checks do not replace live multiplayer validation.
* Replaced the independent talent-build and weapon-catalog submissions with one host-authoritative loadout transaction containing equipment, local item data, talents and Scum stimm nodes.
* A changed BD now invalidates readiness and Realms cannot start its countdown or mission transition until the newest transaction is committed by the native profile synchronizer.
* Empty local-item catalogs are transmitted explicitly, preventing an old forged weapon from being restored after switching back to an official item.
* Preparation rows now represent the last committed loadout rather than a locally saved but not yet synchronized selection.

0.5.5

* Fixed a crash when closing the game while the Realms Loadout workspace was open with an active child page; an already destroyed child view is no longer force-closed.
* Pressing /rl while the official inventory is open now queues the request and opens the workspace automatically after the official profile transaction finishes, instead of rejecting it with a warning.
* Fixed the "weapon sync could not hook the official inventory view" startup warning on machines where the official inventory class loads after Realms Loadout: the inspection-preview hook is now installed through DMF's delayed require path.

0.5.4

* Fixed UI from other mods remaining visible when opening Realms Loadout from the operative selection screen.
* Fixed a crash that could occur during mission completion.
* Further strengthened the separation of Realms Loadout equipment and talent setups from official loadouts.

0.5.2

* Fixed issues where `/rl` talent changes and loadout changes could incorrectly overwrite official data when opening official equipment/talent screens. It also fixes loadout/talent rollback behavior when switching back from official inventory during Realms preparation, preventing unexpected talent rewrites during room flow, and adds safer loading guards to the talent and inventory views so temporary missing resources are handled more gracefully instead of throwing errors.

0.5.1

* Added a button on each Realms preparation player row to open a read-only view of that player's loadout.
* The solo/host talent-point budget slider and the per-player talent-point controls on the preparation screen now go from 0 to 99.
* Added a Stamina attachment option to the Realm Forge attachment list, placed directly after Wounds (fixed +3 stamina).
* Fixed forged and existing local weapons showing their five base stats in alphabetical order: the Forge now automatically reads `base_stat_orders.json` and applies the official order, and existing local weapons are migrated on load.
* Lowered the default trust level (character level) of newly forged weapons from 30 to 1.

0.5.0

* Merge the experimental version into the main version

0.5.0-experimental.4

* Raise the Scum stimm cap from 100 to 103 across the DMF slider, Realms numeric controls, private editor, saved builds and host/client validation.
* Confirm the native full-tree cost: combat 33, concentration 25, durability 20 and celerity 25, totaling 103 points across 29 nodes.
* Keep the default at 30 and preserve existing slider values, ordinary talent limits and native node costs.
* Update English, Simplified Chinese and Traditional Chinese help. Hosts and guests must use this same build for 103-point synchronization.

0.5.0-experimental.3

* Remove the official-points checkbox. The Scum stimm slider now sets 0-100 points directly, with a default of 30 and existing slider values retained.
* Unlock the audited native Stimm Lab branch choices in both the private editor and authoritative host validation. Preserve point costs, prerequisites, native effects and the original inventory.
* Fit talent points, Scum stimm points, aura/keystone choices and one deployment status into one Realms control row. Non-Scum players have no stimm field.
* Keep both numeric fields independent, including paste, click-away confirmation, hold repeat and stale-player protection.
* Remove the standalone talent keybind. Use /rl or the workspace shortcut, then select Talents.
* Update English, Simplified Chinese and Traditional Chinese text. Hosts and guests must update together for the expanded Stimm policy.

0.5.0-experimental.2

* Remove the standalone /talentpoints chat command. Open /rl and select Talents; the optional DMF talent shortcut remains available.
* Update English, Simplified Chinese and Traditional Chinese usage text.

0.5.0-experimental.1

* Combine equipment, Forge, Talent Point Manager functionality and Scum Stimm Lab under one realms\_loadout owner, settings page and workspace.
* Import official presets only for characters without local loadout records. Preserve local additions, deletions, order and active selection when reopening; stop pruning legacy local IDs.
* Link equipment and talent trees to the authoritative local slots, retain per-slot initial trees and migrate saved standalone talent builds without deleting old data.
* Separate custom LoadoutNames keys from official preset names.
* Add official-default Scum stimm points and a custom 0-100 DMF cap; add host-only per-Scum-player controls in Realms.
* Validate and apply stimm recipes with native costs and prerequisites. Sync host limits, enforce reductions immediately, retain desired guest builds and display the unified mod version.
* Retain Mortis workspace/room-control compatibility, native I-key isolation, loading safeguards and disabled/hidden talent diagnostics.

Experimental compatibility release. Host and guests need this same unified build; disable standalone TalentPointManager. Automated Lua, native-rule, persistence, UI-boundary and simulated host/client checks are included in the project. Live game/multiplayer validation remains required.

## 0.4.0 - 2026-09-06

### Fixed

* Fixed the Ogryn Realm Forge displaying human weapons instead of Ogryn weapons when "Remove Weapon Career Restrictions" was enabled.

## 0.4.1 - 2026-09-07

### Fixed

* Isolated the Realms talent view from the live official talent builder definitions by loading a mod-owned snapshot during mod init, so widgets/scenegraph nodes injected by other mods (e.g. MortisBuffManager) no longer appear in the Realms talent page.
* Fixed the Realm Forge marked Perk/Trait border crash: the vendored Forge view elements now preload all of their `view\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\_element\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\_\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\*` packages, and the marked border no longer references `line\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\_thin\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\_dashed\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\_animated`; it uses `frame\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\_corner\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\_2px`, which the same grids already draw, so `Material not found` can no longer occur when a Perk or Trait is marked.
* Treat the Cryptic/Skitarii breed as human-compatible in the local weapon selector and Realm Forge, so Cryptic and human weapons can be shared when "Remove Weapon Career Restrictions" is enabled.
* Prevent the inventory profile spawner from applying Cryptic-exclusive weapon idle animations to non-Cryptic human careers, avoiding a Lua crash when a Broker/Veteran/Zealot/Psyker previews a Cryptic-exclusive weapon (e.g. the phosphor pistol) in the Realms loadout view.
* Added a Broker Stimm Lab Extra Talent Points setting (0-100, default 0) with Realms host synchronization, mirroring the regular Realm Extra Talent Points behavior. Extra Stimm points allow spending beyond the base 30-point tree, but cooldown remains based on the original 30 expertise points and stops increasing once 30 points are spent.

## 0.3.0 - 2026-09-06

### Added

* Declared Realms as a required dependency in `info.json`.
* Added Traditional Chinese (`zh-tw`) and Russian (`ru`) localization for all mod texts.
* Added localized tab prefixes for the loadout page tabs.
* Added localized chat command description for `realms\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\_loadout`.
* Added English `readme.md`, Chinese feature guide (`mod功能.txt`), and Chinese usage guide (`使用说明.txt`).
* Added inventory change detection so newly acquired official weapons are added to the local catalog without overwriting existing local copies.

### Changed

* Weapon mark switching is now always local-only and no longer calls the official backend.
* Sync Official Weapon now refreshes the current preview immediately.
* Opening the loadout page now uses the cached weapon catalog instead of rebuilding the full catalog every time, greatly reducing page-open stutter.
* Catalog cache is automatically invalidated when the official inventory changes or when official items are discarded.

### Fixed

* Fixed a race condition where an unrelated `backend\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\_profile\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\_data\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\_to\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\_profile` call could consume the pending Realms profile override.
* Fixed repeated Sync Official Weapon requests being triggered by clicking the button multiple times.
* Fixed `realms\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\_broker\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\_stimm\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\_builder\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\_view` using the talent builder display name.
* Removed hardcoded tab prefix text and replaced it with localization keys.

## 0.2.0 - Initial Release

* Local copy of the official equipment and talent UI for Realms LAN sessions.
* Local loadout presets, weapon catalog, attachment catalog, and Realm Forge.
* Extra talent points with host/client synchronization.
* Optional weapon career restriction removal.
* Optional uncapped weapon and attachment stats.
* BetterLoadouts and LoadoutNames compatibility.

## 0.1.0

* Added localized loadout pages.
