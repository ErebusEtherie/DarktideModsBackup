# Difficulty, modifiers and Havoc research

Read from the game source on 2026-10-30, not tested in-game. The source can lag the live game. Paths are relative to the `scripts` folder of the [game source](https://github.com/Aussiemon/Darktide-Source-Code).

## Difficulty
`settings/difficulty/danger_settings.lua`. Sedition no longer exists.

| Level | Challenge | Resistance |
|---|---|---|
| Uprising | 2 | 2 |
| Malice | 3 | 3 |
| Heresy | 4 | 4 |
| Damnation | 5 | 4 |
| Auric | 5 | 5 |

- **Challenge** picks enemy health (`DifficultyManager.get_minion_max_health`, table in `settings/difficulty/minion_difficulty_settings.lua`) and attack power. It's read at spawn, in `extension_systems/unit_templates/minion_unit_template.lua`. Auric and Damnation therefore have identical enemy health and power.
- **Resistance** mostly changes what spawns: pacing and horde compositions (`get_table_entry_by_resistance`). A drill spawns a fixed list, so resistance should change little there. Auric's real difficulty is in spawns and mission circumstances, which drills don't reproduce.

## Havoc
Rank is 1-40. `Havoc.generate_havoc_data` in `utilities/havoc.lua` turns it into:

**Base difficulty by rank**

| Rank | Challenge | Resistance |
|---|---|---|
| 1-10 | 3 | 3 |
| 11-20 | 4 | 4 |
| 21-30 | 5 | 4 |
| 31-40 | 5 | 5 |

**Modifiers:** `settings/havoc/havoc_modifier_config.lua` has one entry per rank, naming modifiers and tier levels. `HavocSettings.modifier_templates` (`settings/havoc_settings.lua`) gives each level's values. Examples: `reduce_health_and_wounds`, `reduce_toughness`, `reduce_toughness_regen`, `ammo_pickup_modifier`, `buff_elites`, `buff_specials`, `buff_monsters`, `buff_horde`, `melee_minion_attack_speed`, `ranged_minion_attack_speed`, `melee_minion_power_level_buff`, `melee_minion_permanent_damage`. There are also positive player modifiers, one per 3 ranks (`num_ranks_per_positive_modifier`).

**Circumstances:** `floor(rank / 5)` random ones, capped at `max_circumstances` (2). Ranks 16-29 add `mutator_increased_difficulty`, and 30+ add `mutator_highest_difficulty`. Themes (`darkness`, `ventilation_purge`, `toxic_gas`) are mission-level.

**How the modifiers reach the game:** `managers/game_mode/game_mode_extensions/game_mode_extension_havoc.lua`:
- `get_minion_health_modifier(breed)` adds health by breed tag, and `MinionSpawnManager.spawn_minion` calls it through `game_mode:extension("havoc")`.
- `_on_minion_unit_spawned` applies hit mass and attack speed buffs per breed.
- `_on_player_unit_spawned` applies player modifiers, and `get_power_level_modifier` scales melee power.

**The catch:** that extension doesn't exist in the Psykhanium. Options for a Havoc rank selector:
1. Re-create the effects per drill enemy and on the player, reading the same config tables. Most controlled, and my recommendation.
2. Inject a Havoc extension into the Psykhanium's game mode. Closer to the real thing, but much riskier.

Start with enemy health, since it's the number a damage report is most affected by, and label anything not reproduced.

## Modifiers such as Rotten Armor
Mutators are chosen at mission load from the circumstance (`MutatorManager._load_mutators`), so a running Psykhanium doesn't have them. Many are plain buffs on enemies, which a drill can add itself. The template gives the buff name.

| Modifier | Source | Effect | How a drill could do it |
|---|---|---|---|
| Rotten Armor | `mutator_rotten_armor` in `settings/mutator/templates/mutator_havoc_templates.lua`, buff `mutator_rotten_armor`, breed chances in `settings/havoc/havoc_mutator_local_settings.lua` | Chaos ogryn executor and traitor berserker and executor. Every hit zone becomes Infested armor. Damage taken x0.25 at full health, stepping to 0.5/0.75/1/1.25 at health <= 90/75/50/25% | Add the buff to drill enemies. Also uses a visual override class |
| Toughened Skin | `havoc_toughened_skin` | `ranged_damage_taken_multiplier = 0.1 + 0.01 x rank` | Add the buff, set by rank. It's set server-side, and the Psykhanium is hosted locally |
| Bolstering | `havoc_bolstering` | Up to 5 stacks, each lowering armor-type damage taken: 10% by default, 6% specials, 5% elites, 3% monsters, 2% captains | Add stacks |
| Cranial Corruption | `headshot_parasite_enemies` | Head becomes Infested, and ranged head hits at <=30% health explode | Add the buff, but explosions can hit the player |
| Stimmed Minions | `mutator_stimmed_minions`, `settings/havoc_settings.lua` around line 1016 | Blue -60% damage taken (-55% on Carapace), hit mass x2. Yellow -35% damage taken, `weakspot_damage_taken` 4, +30% attack speed, +5 shots. Red +40% melee speed. Green heals and takes -50% from bleed, burn, electrocution and warp | Add the stim buff |
| Enraged | Havoc | Below 50% health: no stagger, +40% melee speed, hit mass x1.5 | Add the buff |

**"Contaminated stims" wasn't found** under that name in the source, either as a mutator or a buff. The nearest are Stimmed Minions above, and `live_event_broker_stimms` under `settings/mutator/templates/live_event_mutator_templates/`. Check the in-game name with the user. The loaded mutator templates and `settings/circumstance/templates/` are the place to search.

Other enemy-side modifiers, none of them in the drills:

| Modifier | Source | Effect |
|---|---|---|
| Corrupted Enemies | `mutator_corrupted_enemies`, buff `havoc_corrupted_enemies` | On death, leaves a corruption liquid and spreads the buff within 3 m |
| Encroaching Garden | `havoc_encroaching_garden` | Heals allies within 5 m every 2 s. +100% max health |

Rotten Armor reaches damage through `Armor.armor_type`, and the rest through target stats. `damage_and_armor.md` shows where each one enters the calculation. These still apply when reading a recording from a real Havoc mission.

## Implemented (`LoadoutAnalyzer_havoc.lua`), source-read only until confirmed in-game
**Emperor's Fading Light** (`mutator_increased_difficulty`, `mutator_highest_difficulty`): nearly everything in it is pacing and spawning (captains, twins, horde pacing, monster specials, terror events), which fixed drill spawns don't use. That leaves II's `mutator_add_resistance` (+1).
- Its stagger mutator looks like a game bug: the circumstances load `havoc_higher_stagger_thresholds`, but `utilities/attack/stagger.lua` only asks for `mutator_higher_stagger_thresholds`. The Havoc thresholds would never be read. The source can lag, so this should be confirmed before relying on it.

**Stimmed Minions:** `MutatorStimmedMinions` sets `blackboard.stim.can_use_stim` on aggro, then `BtUseStimAction` plays the syringe animation and adds a random entry from `action_data.stim_buffs`.
- The action needs line of sight, so passive drill enemies can't take it. They get the buff directly. Hostile ones use the action, with a hook swapping in a one-entry list, and get the buff directly if they haven't used it after 8 seconds.
- Only breeds with a `stim` blackboard component are eligible. Crushers use the `ogryn_` buff versions, other ogryns use the plain ones, as in their action data.

**Assets:** these mutators declare no packages except visual overrides, so their buff particles should already be available in the Psykhanium. That's an inference from the source. The override armor models (Rotten Armor, Cranial Corruption) need packages, so they're skipped: the effects apply without the model.

**Rank:** a stand-in `havoc` extension is returned through a hook on `GameModeTrainingGrounds.extension` during Havoc drills. `havoc_modifier_config.lua` carries each rank's modifiers forward when it loads, so one entry is the whole rank.

**Player penalties:** these come from the rank, not Emperor's Fading Light. The rank's `add_player_buff` entries (`reduce_toughness`, `reduce_toughness_regen`, `reduce_health_and_wounds`, `havoc_vent_speed_reduction`) are added as externally controlled buffs when the timer starts, and removed before the player is restored. Max toughness is `(base + stat) * toughness_bonus` rounded up, plus flat bonuses, so rank 40's -45 is multiplied by the build's bonus rather than simply subtracted. The report shows the before and after.

**The stim's name:** game strings aren't in the source. The mod looks up `loc_havoc_stimmed_minions_name` at runtime, shows that, and logs it as `havoc menu, in-game stim name`.

**Not reproduced:** positive player modifiers, spawn-based circumstances, themes, Sticky Poxbursters and Thorny Armor.

## Suggested next
Confirm the above in-game, one modifier at a time, watching for crashes from missing assets.
