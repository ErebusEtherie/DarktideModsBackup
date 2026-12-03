# How damage and armor work

Read from the game source on 2026-10-31 (version 1.13.4), not measured in-game. Paths are relative to the source's `scripts` folder. The main file is `utilities/attack/damage_calculation.lua`, function `DamageCalculation.calculate`. Which armor each enemy has is in `enemy_armor_types.md`.

## Order of operations
1. **Power.** The weapon's power level is scaled by charge (`PowerLevel.scale_by_charge_level`), then multiplied by the power modifiers (`power_level_modifier`, `ranged_power_level_modifier` and similar, added together in `PowerLevel.power_level_buff_modifier`). The profile's power distribution then gives the attack power (`utilities/attack/damage_profile.lua`).
2. **Base damage** = 20 x attack power / 10000 (`settings/damage/power_level_settings.lua`).
3. **Buffs.** `damage` = base x (damage buffs x damage taken terms) + flat bonuses, in `_base_damage`. `_calculate_damage_buff` adds nearly all attacker damage stats together, so two +10% buffs give +20%, not +21%. The target's damage taken terms multiply each other.
4. **Armor and rending.** `damage` is multiplied by the armor damage modifier (ADM), raised by rending. See below.
5. **Finesse.** A weakspot hit or a crit adds a boost. See below.
6. **Backstab and flanking** add to the running total.
7. **Multipliers.** Hit zone (`hitzone_damage_multiplier` on the breed), damage over time (`dot_damage_multiplier`), attacker armor stat (such as `super_armor_damage`), target armor stat, then diminishing returns on breeds that have them.

Because armor comes before finesse, and step 3 stats are additive, a stat's value depends on what else the build has. Show the terms rather than adding percentages.

## Which armor a hit uses
`_character_armor_type` in `utilities/attack/armor.lua`, first match wins (the first three don't apply to a captain's void shield zone):
1. Keyword `super_armor_override`: Carapace.
2. Keyword `infested_head_armor_override` on a head hit: Infested (Cranial Corruption).
3. Keyword `rotten_armor`: the zone's override, Infested on the zones it lists (Rotten Armor).
4. Target has toughness and a `toughness_armor_type`: that type, usually `void_shield`.
5. The breed's `hitzone_armor_override` for the zone, otherwise its `armor_type`. Stagger (`impact`) ignores the zone override.

A head can be better armored than the body. A Scab Mauler is Flak with a Carapace head, so a headshot is not automatically the better shot.

## Armor damage modifier
`DamageProfile.armor_damage_modifier` in `utilities/attack/damage_profile.lua`. Where the value comes from, first found wins:
- Ranged attacks: the target settings' or profile's `armor_damage_modifier_ranged`. It's a `near` and a `far` value, blended by distance between the profile's `ranges`, and each can also blend toward `armor_damage_modifier_ranged_charged` by charge level.
- Others: the target settings' or profile's `armor_damage_modifier`.
- Fallback, `default_armor_damage_modifier` in `power_level_settings.lua`:

| Armor | Display name | Attack | Stagger |
|---|---|---|---|
| `unarmored` | Unarmored | 1 | 1 |
| `armored` | Flak | 0.5 | 0.5 |
| `resistant` | Unyielding | 1 | 1 |
| `berserker` | Maniac | 0.75 | 0.75 |
| `super_armor` | Carapace | 0 | 0.5 |
| `disgustingly_resilient` | Infested | 0.8 | 0.8 |
| `void_shield` | Void shield | 0.8 | 0.8 |

Weapons normally set their own values, so read the weapon's profile for real numbers. Profiles are under `settings/equipment/weapon_templates/`, and shared ones are under `settings/damage/damage_profiles/`.

Special cases:
- **Crits** add the profile's `crit_mod` for that armor (default 0), and the result is never below 0.25 (`min_crit_mod`). A crit therefore always does something to Carapace, even with an ADM of 0.
- **Armor penetrating** attacks read the ADM as if Flak were Unarmored and Carapace were Flak.
- **Charged weapons:** the Helborne Lasgun's near Carapace ADM goes from `lerp_0_05` uncharged to `lerp_0_5` at full charge.
- **Ranges:** a table value such as `lerp_0_5` is a range, here 0.305 to 0.695, and the weapon's stat picks the point in it (`damage_lerp_values` in `settings/damage/damage_profile_settings.lua`). This is how `base_stats` sliders change armor damage.

## Rending
`_rending_multiplier` adds every rending stat that applies (attacker, target brittleness, crit, backstab, flanking, staggered, melee, ranged, close range and others) and caps the sum at 1. It only works on Flak, Carapace, Unyielding and Maniac, because `rending_armor_type_multiplier` in `settings/damage/armor_settings.lua` leaves out Unarmored and Infested. Rending does nothing to Poxwalkers.

With ADM `a`, rending `r` and the part lost to armor `1 - a`:
- `a >= 1`: multiplier = `a + 0.25r`
- `1 - a < r`: multiplier = `1 + 0.25(r - (1 - a))`
- otherwise: multiplier = `a + r`

Rending first fills in the damage armor removed, at full value. Anything beyond that counts at a quarter.

## Finesse: weakspots and crits
`_finesse_boost_damage`, used when the hit is a weakspot or a crit.

**Boost amount.** A weakspot adds `finesse_boost` from the target settings, default 0.5. If base damage is 0 at this point, it uses `finesse_boost_no_base_damage` instead. A crit adds `crit_boost`, default 0.5. The total is capped at 1 and read from the curve `{0, 0.3, 0.6, 0.8, 1}`, then multiplied by `boost_curve_multiplier_finesse`, default 0.5.

| Hit, with defaults | Amount | Curve | Boost |
|---|---|---|---|
| Weakspot or crit alone | 0.5 | 0.6 | +30% |
| Weakspot and crit | 1 | 1 | +50% |

**Bonus damage** = the larger of (armored damage, rending damage, minimum) x boost x finesse stats. The minimum is 20% of damage computed against an easier armor (`boost_damage_armor_conversion`: Flak, Maniac and Infested read as Unarmored, Carapace reads as Flak). That's why weakspots still hurt Carapace when the ADM is near zero.

**Finesse stats** add together: `weakspot_damage`, its ranged and melee versions, `critical_strike_damage` and its versions, `critical_strike_weakspot_damage`, `finesse_modifier_bonus` and the target's `weakspot_damage_taken`. The stats only scale the boost, so +50% weakspot damage on a +30% boost is about +15% of the hit, not +50%.

**Weakspot types** (`settings/damage/weakspot_settings.lua`, listed per breed in `hit_zone_weakspot_types`) change the weakspot's amount: `protected` subtracts 0.5, `protected_weakspot` multiplies by 0.25, and `shield` makes it 0 and isn't a weakspot hit. A zone with no type returns a flat amount of 1. A hit only counts as a weakspot on a listed zone, or with the keyword `guaranteed_weakspot_on_hit`.

## Distance
`ranged_close` is 12.5 m and `ranged_far` is 30 m (`settings/damage/damage_settings.lua`). `damage_near`, `damage_far` and `ranged_damage_far` blend between them, by the square root of how far along the hit is. Close range rending and `finesse_close_range_modifier` apply under 12.5 m. A weapon's ADM has its own `ranges`.

## Charged weapons
With no `charge_level_scaler`, power is multiplied directly by the charge level. `fully_charged_damage` only counts at a charge level of exactly 1. The example below is the Helborne Lasgun (`lasgun_p2`) ammo use, `ammunition_usage_min` and `_max` in its weapon template, spent in `_spend_ammunition` in `extension_systems/weapon/actions/action_shoot.lua`. Ammo per shot is scaled by charge and the shot is one beam, so a drop in the ammo counter isn't a shot count.

| Charge | Ammo used |
|---|---|
| 0 | 2 |
| 0.5 | 4 |
| 1 | 6 |

## Enemy damage reduction
These change the target's side of the calculation, and show up in recordings as lower damage per hit: `damage_taken_multiplier`, `damage_taken_modifier`, `ranged_damage_taken_multiplier` and the melee, warp and non-warp versions in step 3, the target armor stat in step 7, and `weakspot_damage_taken` in finesse. Havoc uses all of these. See `difficulty_and_modifiers_research.md`.
