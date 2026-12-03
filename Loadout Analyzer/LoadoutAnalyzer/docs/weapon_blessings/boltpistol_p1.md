# boltpistol_p1

Kind: ranged. Weapons in the game files: `boltpistol_p1_m1`, `boltpistol_p1_m2`.

10 blessings. Tier 1 is the base value and tier 4 the maximum. Weapon names are only known for weapons in `loadouts.json`.

## (no in-game name) rending_on_crit

- Item: none in the exported item list (a template with no in-game name)
- Trait template: `weapon_trait_bespoke_boltpistol_p1_rending_on_crit`
- Loadout Analyzer: Passive: nothing switches it on or off while the weapon is wielded, so the report shows only what it added.

In-game description: none exported.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| rend | +30% | +40% | +50% | +60% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_boltpistol_p1_rending_on_crit`:

- `conditional_stat_buffs.critical_strike_rending_multiplier`: 1
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `stat_buffs.critical_strike_rending_multiplier`: 0.3 / 0.4 / 0.5 / 0.6  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_boltpistol_p1_rending_on_crit`
Template as defined in the game files (before any tier override):

- `class_name` = buff
- `conditional_stat_buffs.critical_strike_rending_multiplier` = 1
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `hide_icon_in_hud` = true
- `predicted` = false

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.critical_strike_rending_multiplier` | 0.3 | 0.4 | 0.5 | 0.6 |

---

## (no in-game name) suppression_on_close_kill

- Item: none in the exported item list (a template with no in-game name)
- Trait template: `weapon_trait_bespoke_boltpistol_p1_suppression_on_close_kill`
- Mechanism: `proc_buff`, `triggered by on_kill`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description: none exported.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| range | 5m | 6m | 7m | 8m |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_boltpistol_p1_suppression_on_close_kill`:

- `active_duration`: 1.5
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `cooldown_duration`: 0
- `proc_events.on_kill`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_boltpistol_p1_suppression_on_close_kill`
Template as defined in the game files (before any tier override):

- `active_duration` = 1.5
- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `cooldown_duration` = 0
- `predicted` = false
- `proc_events.on_kill` = 1
- `proc_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1451))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `suppression_settings.suppression_value` | 15 | 20 | 25 | 30 |

Tier overrides that are the same on every tier:

- `suppression_settings.distance` = 12
- `suppression_settings.instant_aggro` = true
- `suppression_settings.suppression_falloff` = false

---

## Deadly Accurate

- Item: `content/items/traits/bespoke_boltpistol_p1/crit_weakspot_finesse`
- Trait template: `weapon_trait_bespoke_boltpistol_p1_crit_weakspot_finesse`
- Loadout Analyzer: Passive: nothing switches it on or off while the weapon is wielded, so the report shows only what it added.

In-game description, with each tier filled in:

- Tier 1: +70% Critical Weak Spot Damage.
- Tier 2: +80% Critical Weak Spot Damage.
- Tier 3: +90% Critical Weak Spot Damage.
- Tier 4: +100% Critical Weak Spot Damage.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| crit_weakspot_damage | +70% | +80% | +90% | +100% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_boltpistol_p1_crit_weakspot_finesse`:

- `conditional_stat_buffs.critical_strike_weakspot_damage`: 0.5
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `stat_buffs.critical_strike_weakspot_damage`: 0.7 / 0.8 / 0.9 / 1  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_boltpistol_p1_crit_weakspot_finesse`
Template as defined in the game files (before any tier override):

- `class_name` = buff
- `conditional_stat_buffs.critical_strike_weakspot_damage` = 0.5
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `hide_icon_in_hud` = true
- `predicted` = false

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.critical_strike_weakspot_damage` | 0.7 | 0.8 | 0.9 | 1 |

---

## Execution

- Item: `content/items/traits/bespoke_boltpistol_p1/damage_vs_stagger`
- Trait template: `weapon_trait_bespoke_boltpistol_p1_stagger_bonus_damage` (paired by placeholders and 5 families, because the item list does not name its template: check the numbers in game)
- Loadout Analyzer: Passive: nothing switches it on or off while the weapon is wielded, so the report shows only what it added.

In-game description, with each tier filled in:

- Tier 1: +5% Damage Bonus vs Staggered enemies.
- Tier 2: +10% Damage Bonus vs Staggered enemies.
- Tier 3: +15% Damage Bonus vs Staggered enemies.
- Tier 4: +20% Damage Bonus vs Staggered enemies.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| vs_stagger | +5% | +10% | +15% | +20% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_boltpistol_p1_stagger_bonus_damage`:

- `conditional_stat_buffs.damage_vs_staggered`: 0.2
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `stat_buffs.damage_vs_staggered`: 0.05 / 0.1 / 0.15 / 0.2  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_boltpistol_p1_stagger_bonus_damage`
Template as defined in the game files (before any tier override):

- `class_name` = buff
- `conditional_stat_buffs.damage_vs_staggered` = 0.2
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `hide_icon_in_hud` = true
- `predicted` = false

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.damage_vs_staggered` | 0.05 | 0.1 | 0.15 | 0.2 |

---

## Gloryhunter

- Item: `content/items/traits/bespoke_boltpistol_p1/toughness_on_elite_kills`
- Trait template: `weapon_trait_bespoke_boltpistol_p1_toughness_on_elite_kills`
- Mechanism: `proc_buff`, `triggered by on_kill`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: +18% Toughness on Elite Kill.
- Tier 2: +22% Toughness on Elite Kill.
- Tier 3: +26% Toughness on Elite Kill.
- Tier 4: +30% Toughness on Elite Kill.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| toughness | +18% | +22% | +26% | +30% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_boltpistol_p1_toughness_on_elite_kills`:

- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `proc_events.on_kill`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_boltpistol_p1_toughness_on_elite_kills`
Template as defined in the game files (before any tier override):

- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks` = 1
- `predicted` = false
- `proc_events.on_kill` = 1
- `proc_func` = `shared_buff_functions.regain_toughness_proc_func` ([source](functions.md#h-shared_buff_functions-regain_toughness_proc_func))
- `toughness_fixed_percentage` = 0.05

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `toughness_fixed_percentage` | 0.18 | 0.22 | 0.26 | 0.3 |

---

## Lethal Proximity

- Item: `content/items/traits/bespoke_boltpistol_p1/close_explosion`
- Trait template: `weapon_trait_bespoke_boltpistol_p1_close_explosion`
- Loadout Analyzer: Passive: nothing switches it on or off while the weapon is wielded, so the report shows only what it added.

In-game description, with each tier filled in:

- Tier 1: Point blank shots cause an explosion. Explosion Radius increases by +10%.
- Tier 2: Point blank shots cause an explosion. Explosion Radius increases by +15%.
- Tier 3: Point blank shots cause an explosion. Explosion Radius increases by +20%.
- Tier 4: Point blank shots cause an explosion. Explosion Radius increases by +25%.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| radius | +10% | +15% | +20% | +25% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_boltpistol_p1_close_explosion`:

- `conditional_stat_buffs.explosion_arming_distance_multiplier`: 0
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `stat_buffs.explosion_radius_modifier`: 0.1 / 0.15 / 0.2 / 0.25  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_boltpistol_p1_close_explosion`
Template as defined in the game files (before any tier override):

- `class_name` = buff
- `conditional_stat_buffs.explosion_arming_distance_multiplier` = 0
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `stat_buffs.explosion_radius_modifier` = 0.1

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.explosion_radius_modifier` | 0.1 | 0.15 | 0.2 | 0.25 |

---

## Point Blank

- Item: `content/items/traits/bespoke_boltpistol_p1/crit_chance_bonus_on_melee_kills`
- Trait template: `weapon_trait_bespoke_boltpistol_p1_crit_chance_bonus_on_melee_kills`
- Mechanism: `proc_buff`, `triggered by on_kill`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +14% Ranged Critical Chance after Melee Kill for 3.5 seconds.
- Tier 2: +16% Ranged Critical Chance after Melee Kill for 3.5 seconds.
- Tier 3: +18% Ranged Critical Chance after Melee Kill for 3.5 seconds.
- Tier 4: +20% Ranged Critical Chance after Melee Kill for 3.5 seconds.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| crit_chance | +14% | +16% | +18% | +20% |
| time | 3.5 | 3.5 | 3.5 | 3.5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_boltpistol_p1_crit_chance_bonus_on_melee_kills`:

- `active_duration`: 3.5
- `check_proc_func`: `check_proc_functions.on_melee_kill` ([source](functions.md#h-check_proc_functions-on_melee_kill))
- `proc_events.on_kill`: 1
- `proc_stat_buffs.ranged_critical_strike_chance`: 0.14 / 0.16 / 0.18 / 0.2  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_boltpistol_p1_crit_chance_bonus_on_melee_kills`
Template as defined in the game files (before any tier override):

- `active_duration` = 2
- `check_proc_func` = `check_proc_functions.on_melee_kill` ([source](functions.md#h-check_proc_functions-on_melee_kill))
- `class_name` = proc_buff
- `predicted` = false
- `proc_events.on_kill` = 1
- `proc_stat_buffs.ranged_critical_strike_chance` = 0.05

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `proc_stat_buffs.ranged_critical_strike_chance` | 0.14 | 0.16 | 0.18 | 0.2 |

Tier overrides that are the same on every tier:

- `active_duration` = 3.5

---

## Puncture

- Item: `content/items/traits/bespoke_boltpistol_p1/bleed_on_ranged_hit`
- Trait template: `weapon_trait_bespoke_boltpistol_p1_bleed_on_ranged` (paired by placeholders and 2 families, because the item list does not name its template: check the numbers in game)
- Mechanism: `proc_buff`, `triggered by on_hit`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: Ranged hits add 1 stacks of bleed to enemies.
- Tier 2: Ranged hits add 2 stacks of bleed to enemies.
- Tier 3: Ranged hits add 3 stacks of bleed to enemies.
- Tier 4: Ranged hits add 4 stacks of bleed to enemies.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| stacks | 1 | 2 | 3 | 4 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_boltpistol_p1_bleed_on_ranged`:

- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_boltpistol_p1_bleed_on_ranged`
Template as defined in the game files (before any tier override):

- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_hit` = 1
- `proc_func` = `buff_utils.add_debuff_on_hit_proc` ([source](functions.md#h-buff_utils-add_debuff_on_hit_proc))
- `start_func` = `buff_utils.add_debuff_on_hit_start` ([source](functions.md#h-buff_utils-add_debuff_on_hit_start))
- `target_buff_data.internal_buff_name` = bleed
- `target_buff_data.max_stacks` = 31
- `target_buff_data.num_stacks_on_proc` = 1

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `target_buff_data.num_stacks_on_proc` | 1 | 2 | 3 | 4 |

---

## Run 'n' Gun

- Item: `content/items/traits/bespoke_boltpistol_p1/allow_hipfire_while_sprinting`
- Trait template: `weapon_trait_bespoke_boltpistol_p1_hipfire_while_sprinting` (paired by placeholders and 15 families, because the item list does not name its template: check the numbers in game)
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: You can Hipfire with this weapon while Sprinting. +6% Close Damage while Sprinting. Also reduces weapon spread at all times by -30%.
- Tier 2: You can Hipfire with this weapon while Sprinting. +9% Close Damage while Sprinting. Also reduces weapon spread at all times by -30%.
- Tier 3: You can Hipfire with this weapon while Sprinting. +12% Close Damage while Sprinting. Also reduces weapon spread at all times by -30%.
- Tier 4: You can Hipfire with this weapon while Sprinting. +15% Close Damage while Sprinting. Also reduces weapon spread at all times by -30%.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| damage_near | +6% | +9% | +12% | +15% |
| weapon_spread | -30% | -30% | -30% | -30% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_boltpistol_p1_hipfire_while_sprinting`:

- `conditional_keyword_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs.damage_near`: 0.06 / 0.09 / 0.12 / 0.15  (tier 1 / 2 / 3 / 4)
- `conditional_stat_buffs_func`: `conditional_functions.all()` ([source](functions.md#h-conditional_functions-all))
- `keywords[1]`: allow_hipfire_during_sprint
- `stat_buffs.spread_modifier`: -0.3

### Full buff templates

#### Buff `weapon_trait_bespoke_boltpistol_p1_hipfire_while_sprinting`
Template as defined in the game files (before any tier override):

- `check_active_func` = `conditional_functions.all()` ([source](functions.md#h-conditional_functions-all))
- `class_name` = buff
- `conditional_keyword_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs.damage_near` = 0.1
- `conditional_stat_buffs_func` = `conditional_functions.all()` ([source](functions.md#h-conditional_functions-all))
- `keywords[1]` = allow_hipfire_during_sprint
- `predicted` = false
- `stat_buffs.spread_modifier` = -0.3

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `conditional_stat_buffs.damage_near` | 0.06 | 0.09 | 0.12 | 0.15 |

Tier overrides that are the same on every tier:

- `stat_buffs.spread_modifier` = -0.3

---

## Surgical

- Item: `content/items/traits/bespoke_boltpistol_p1/crit_chance_based_on_aim_time`
- Trait template: `weapon_trait_bespoke_boltpistol_p1_crit_chance_based_on_aim_time`
- Mechanism: `stepped_stat_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +10% Critical Chance for every 0.45 second while aiming. Stacks 10 times. Discharges all stacks upon firing.
- Tier 2: +10% Critical Chance for every 0.4 second while aiming. Stacks 10 times. Discharges all stacks upon firing.
- Tier 3: +10% Critical Chance for every 0.35 second while aiming. Stacks 10 times. Discharges all stacks upon firing.
- Tier 4: +10% Critical Chance for every 0.3 second while aiming. Stacks 10 times. Discharges all stacks upon firing.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| crit_chance | +10% | +10% | +10% | +10% |
| stacks | 10 | 10 | 10 | 10 |
| time | 0.45 | 0.4 | 0.35 | 0.3 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_boltpistol_p1_crit_chance_based_on_aim_time`:

- `conditional_stat_buffs.critical_strike_chance`: 0.05
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `stat_buffs.critical_strike_chance`: 0.1

### Full buff templates

#### Buff `weapon_trait_bespoke_boltpistol_p1_crit_chance_based_on_aim_time`
Template as defined in the game files (before any tier override):

- `bonus_step_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2792))
- `class_name` = stepped_stat_buff
- `conditional_stat_buffs.critical_strike_chance` = 0.05
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `duration_per_stack` = 1
- `max_stacks` = 1
- `min_max_step_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2789))
- `predicted` = false
- `stack_offset` = -1
- `start_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2782))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `duration_per_stack` | 0.45 | 0.4 | 0.35 | 0.3 |

Tier overrides that are the same on every tier:

- `stat_buffs.critical_strike_chance` = 0.1

---
