# How critical strikes work

Read from the game source on 2026-10-31 (version 1.13.4), not measured in-game. Paths are relative to the source's `scripts` folder. What a crit does to damage is in `damage_and_armor.md`.

## Chance
`CriticalStrike.chance` in `utilities/attack/critical_strike.lua`:

chance = archetype base + `critical_strike_chance` + melee or ranged chance + the weapon's `critical_strike.chance_modifier`

Clamped to 0-1, then multiplied by `1 - critical_strike_chance_to_damage_convert`. Before the roll it's rounded to 2 decimals.

| Class | Base (`settings/archetype/archetypes/`) |
|---|---|
| Veteran, Psyker, Hive Scum | 10% |
| Arbites, Skitarii | 7.5% |
| Zealot | 5% |
| Ogryn | 2.5% |

Keywords override this: `prevent_critical_strike` gives 0, and `guaranteed_critical_strike` and its melee and ranged versions give 1, as does an action's auto crit (`_check_for_critical_strike` in `extension_systems/weapon/actions/action_weapon_base.lua`). Prevent wins over guarantee.

## The roll isn't a plain random chance
`PseudoRandomDistribution.flip_coin` in `utilities/pseudo_random_distribution.lua` uses a pseudo-random distribution. `c` comes from the `P2C` table for the chance:
1. Draw from the seed. If the draw is under `c`, a second draw is a plain roll at the listed chance, and the counter doesn't change.
2. Otherwise the second draw crits if it's under `n x c`, where `n` is the counter (`prd_state`). A crit resets `n` to 1, and a miss adds 1, up to `max_prd_state`.

So the long-run rate follows the listed chance, while long dry streaks and crit clusters are rarer than with independent rolls. Three consequences for reading recordings:
- `analyze_rec.py`'s z-score assumes independent rolls. Real crit counts vary less than that, so the z-score is conservative: a gap that reaches |z| 2 is at least that unusual.
- A chance of 0 or 1 returns without using the seed or changing the counter.
- The seed and counter live in the player's `critical_strike` component, and aren't per weapon.

## What counts as one roll
- **Melee:** one roll when the sweep starts (`action_sweep.lua`). Every enemy in that swing shares the result, so hit counts inflate crit counts compared with roll counts.
- **Single-shot ranged:** one roll per shot (`action_shoot.lua`).
- **Automatic ranged:** `_check_for_auto_critical_strike` rolls per shot unless a crit is already active, and a crit lasts for the weapon's `critical_strike.max_critical_shots` shots (default 1).
- **Other actions** that roll: `action_chain_lightning.lua`, `action_spawn_projectile.lua`, `action_trigger_explosion.lua` and `action_throw_grenade.lua`. Rolls from the blitz and combat ability slots are skipped unless the action forces them.

A successful roll raises `on_critical_strike`, which is what crit-triggered talents and blessings listen to.

## Lucky Bullet changes the sequence
On Ogryns with `ogryn_leadbelcher` or `ogryn_leadbelcher_improved`, `action_shoot.lua` calls `_check_for_lucky_strike` before the crit roll. Its chance is the talent's `free_ammo_proc_chance` (15%) or `increased_passive_proc_chance` (12%), in `settings/talent/talent_settings_ogryn.lua`, plus `leadbelcher_chance_bonus`.
- It uses the same roll function, seed and counter as crits.
- It always advances the seed, and only updates the counter if it triggers.
- Starting an automatic burst can advance the seed twice before the first crit roll.
- With `ogryn_leadbelcher_auto_crit`, a Lucky Bullet shot is a guaranteed crit.

So on these builds crits aren't independent of Lucky Bullet, and a triggered Lucky Bullet usually resets the crit counter. Expect a gap from a simple per-shot model.

## Surgical
`chance_based_on_aim_time` in `settings/buff/weapon_traits_buff_templates/base_weapon_trait_buff_templates.lua`, cloned per weapon. It's a stepped buff: while aiming, 0 to 10 steps build with time since aiming began or the last shot, whichever is later. Each step gives the blessing's crit chance, which `settings/equipment/weapon_traits/weapon_traits_bespoke_<weapon>.lua` sets per tier. Shots while not aiming get no steps, so a recording's crit rate depends on how long each shot was held. Check the `chance` recorded on each `crit_roll` rather than assuming the maximum.
