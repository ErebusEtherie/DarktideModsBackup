# Realms Loadout 0.8.1

Manage custom equipment, cosmetics, weapon forging, talent builds and Scum stimm recipes in one window. Designed for SoloPlay and Realms, with host-authoritative rules in Realms rooms.

## How to use

Type /rl to open the workspace and select its Talents tab. No key binding is required. An optional workspace shortcut is available in this mod's DMF settings; select Talents inside the workspace. Close the original inventory first. The original I-key inventory remains separate.

This edition includes Talent Point Manager functionality. Disable the separate TalentPointManager mod before using it. Install one realms_loadout copy only.

## Local loadouts

On its first successful initialization, RL copies the character's official presets, equipment, cosmetics and native point budgets into local storage. Subsequent opens, edits and deletions use these local records. With the full cosmetic catalog turned off, the selection shows cosmetics owned at the time of import.

Existing local equipment and saved Talent Point Manager builds are migrated without deleting the old data. Guest talent builds remain separate from the local build so host restrictions can be applied without discarding the full local selection.

## Talents and Scum stimms

- Configure 0-99 ordinary talent points, multiple auras and multiple keystones. Points, prerequisites and unaudited exclusive choices still apply.
- Keep the existing compatible talent modifier combinations and optional bot talent settings.
- Set Scum stimm points directly with the DMF slider, from 0 to 103 (default 30). Selecting every Stimm Lab node costs 103 points. Combine the native combat, durability, concentration and celerity branches while retaining costs and prerequisites. These settings apply to local/SoloPlay and initial Realms rules.
- Realms hosts can set talent points, auras and keystones for individual players. A single compact row contains these controls and deployment status; Scum players also have a stimm point field in that same row. Other classes use the ordinary layout without a stimm field. Guests use the host's limits; the host applies tighter limits immediately.
- Realms uses one host-authoritative BD transaction for equipment, local item data, talents and Scum stimms. Changing a BD clears readiness, and mission start remains blocked until the newest transaction is committed by the native profile synchronizer.
- Room controls show realms_loadout deployment status and version. Disconnects, rejoining and loading transitions retire stale rules and requests.

## Equipment and interface

Retains equipment and cosmetic presets, Forge, local weapon and curio catalogs, weapon stats, blessings, perks and appearance controls. Native inventory tabs and preset controls keep equipment and talents in the same workspace. Scum characters have a Stimm Lab tab.

Compatible with Mortis Buff Manager's workspace and Realms controls, and with BetterLoadouts and LoadoutNames. Mortis remains a separate optional mod. Talent diagnostics are disabled and hidden.

## Requirements

Darktide Mod Loader and Darktide Mod Framework, plus SoloPlay or Realms for custom gameplay. When using Realms, install its dependencies and use the same unified realms_loadout build on the host and guests. The separate TalentPointManager mod is replaced by this edition.

## Realms network behavior

- When room rules allow a loadout change, opening your inventory with the I key or locker switches an active RL loadout to your official loadout before the original inventory appears. Closing it keeps the official loadout. Opening RL with an active local preset can submit it under the existing room rules. An empty local preset list stays empty.
- A changed RL build is submitted as one snapshot. The host validates its equipment, talents and rules revision, updates Realms' native connection profile and later-joiner snapshot, then acknowledges only after synchronization is stable. The client also waits for its actual local profile to match the acknowledged snapshot.
- Saved profiles retain their boolean `loadout_item_data.custom` metadata throughout validation and submission. This workspace-isolation marker is not an equipment slot; malformed slot data and invalid item identities are still rejected. Existing saved loadouts do not need to be recreated.
- Identical requests do not create another transaction. Countdown validation never reapplies the build. If a native update changes an accepted profile, readiness is blocked until a fresh transaction is confirmed.
- Transactions include host and client lifetime tokens, so disabling/re-enabling the mod cannot reuse an old build's acknowledgement. Equipment inspection caches are published only after the complete transaction commits.
- Registered network handlers do not imply that a guest has enabled RL. Peer discovery only sends an invitation; the guest must complete a handshake bound to the current host before it joins the transaction start barrier. Handshake sends are retried until participation is confirmed.
- Before taking over a remote player's talents, the host retains that player's native baseline for explicit-disable restoration. The baseline is scoped to its character, connection and native player instance; submitted custom builds are never treated as official data. Protocol restarts retain the baseline while that same player remains connected; actual departure discards it. Talent restoration preserves the currently equipped items.
- Hosts and guests can edit local presets while mission loadout changes are disabled. Applying a preset follows the host's Realms policy. Finalization blocks new submissions.
- This network repair uses `loadout_transaction_v4` (protocol 3). Hosts and custom-loadout guests must update together. RL does not block ready actions or cancel readiness during transaction negotiation or synchronization; Realms owns preparation and final native synchronization, without a companion Realms patch. An older host cannot accept this build's custom transactions; its official loadouts remain native.
- Ready status does not confirm that the latest RL build has applied. Check `/realms_loadout_transaction` for `status=committed` before starting if that build is required; a submission still being constructed can miss the finalization window.

Restart the game completely on both host and clients after installing. `/realms_loadout_transaction` reports local mode, transaction state and rejection/wait reasons. Automated regression checks are maintained separately under `../realms loadout tests or bak/tests/README.md`, outside this mod's distribution folder; real multiplayer testing is still required.

Local submission failures are logged when their reason changes, not on every retry. Normal loading and workspace waits use debug logging. A `local submission built again` message only means construction recovered; the transaction still has to reach `committed` through native synchronization.

If the running session first loaded RL after the original profile was replaced, restart the game and join a new session to obtain a fresh profile.

## Vortex installation

- Close the game. Disable the separate TalentPointManager and previous realms_loadout installation.
- Import this ZIP using Install From File, enable it and deploy.
- Place realms_loadout after SoloPlay or Realms in the mod load order.
- Keep existing local save files to migrate your builds and loadouts.

## Manual installation

- Close the game. Replace the previous mod folder with the folder in the ZIP, producing mods/realms_loadout.
- Add realms_loadout once in mods/mod_load_order.txt after SoloPlay or Realms; remove or disable the separate TalentPointManager entry.
- Keep local save files. Open the workspace with /rl.

## Credits

Original Realms Loadout by Tokyovania. Unified talent and stimm management by IRONCROWY. Realms by deluxghost; native game assets by Fatshark.
