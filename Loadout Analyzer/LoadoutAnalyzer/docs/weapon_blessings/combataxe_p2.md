# combataxe_p2

Kind: melee. Weapons in the game files: `combataxe_p2_m1`, `combataxe_p2_m2`, `combataxe_p2_m3` (Atrox Mk VII Tactical Axe).

11 blessings. Tier 1 is the base value and tier 4 the maximum. Weapon names are only known for weapons in `loadouts.json`.

## Agile

- Item: `content/items/traits/bespoke_combataxe_p2/dodge_count_reset_on_weakspot_hit`
- Trait template: `weapon_trait_bespoke_combataxe_p2_weakspot_hit_resets_dodge_count` (paired by placeholders and 2 families, because the item list does not name its template: check the numbers in game)
- Mechanism: `proc_buff`, `triggered by on_hit`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Refreshed Dodge Efficiency on Weak Spot Hit. +2.5% Melee Weakspot Damage.
- Tier 2: Refreshed Dodge Efficiency on Weak Spot Hit. +5% Melee Weakspot Damage.
- Tier 3: Refreshed Dodge Efficiency on Weak Spot Hit. +7.5% Melee Weakspot Damage.
- Tier 4: Refreshed Dodge Efficiency on Weak Spot Hit. +10% Melee Weakspot Damage.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| melee_weakspot_damage | +2.5% | +5% | +7.5% | +10% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_combataxe_p2_weakspot_hit_resets_dodge_count`:

- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs.melee_weakspot_damage`: 0.025 / 0.05 / 0.075 / 0.1  (tier 1 / 2 / 3 / 4)
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_combataxe_p2_weakspot_hit_resets_dodge_count`
Template as defined in the game files (before any tier override):

- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs.melee_weakspot_damage` = 0.025
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `force_predicted_proc` = true
- `predicted` = false
- `proc_events.on_hit` = 1
- `proc_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2654))
- `start_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2648))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `conditional_stat_buffs.melee_weakspot_damage` | 0.025 | 0.05 | 0.075 | 0.1 |

---

## All or Nothing

- Item: `content/items/traits/bespoke_combataxe_p2/power_bonus_scaled_on_stamina`
- Trait template: `weapon_trait_bespoke_combataxe_p2_power_bonus_scaled_on_stamina`
- Mechanism: `stepped_stat_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Up to +25% Strength, as Stamina depletes.
- Tier 2: Up to +30% Strength, as Stamina depletes.
- Tier 3: Up to +35% Strength, as Stamina depletes.
- Tier 4: Up to +40% Strength, as Stamina depletes.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| power_level | +25% | +30% | +35% | +40% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_combataxe_p2_power_bonus_scaled_on_stamina`:

- `conditional_stat_buffs.melee_power_level_modifier`: 0.05 / 0.06 / 0.07 / 0.08  (tier 1 / 2 / 3 / 4)
- `conditional_stat_buffs.power_level_modifier`: 0.1
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_combataxe_p2_power_bonus_scaled_on_stamina`
Template as defined in the game files (before any tier override):

- `bonus_step_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-794))
- `class_name` = stepped_stat_buff
- `conditional_stat_buffs.power_level_modifier` = 0.1
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks` = 1
- `min_max_step_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-791))
- `predicted` = false
- `stack_offset` = -1
- `start_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-786))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `conditional_stat_buffs.melee_power_level_modifier` | 0.05 | 0.06 | 0.07 | 0.08 |

---

## Brutal Momentum

- Item: `content/items/traits/bespoke_combataxe_p2/infinite_melee_cleave_on_weakspot_kill`
- Trait template: `weapon_trait_bespoke_combataxe_p2_infinite_melee_cleave_on_weakspot_kill`
- Loadout Analyzer: Passive: nothing switches it on or off while the weapon is wielded, so the report shows only what it added.

In-game description, with each tier filled in:

- Tier 1: +7.5% Weak Spot Damage. Weakspot Kills also ignore Enemy Hit Mass.
- Tier 2: +10% Weak Spot Damage. Weakspot Kills also ignore Enemy Hit Mass.
- Tier 3: +12.5% Weak Spot Damage. Weakspot Kills also ignore Enemy Hit Mass.
- Tier 4: +15% Weak Spot Damage. Weakspot Kills also ignore Enemy Hit Mass.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| weakspot_damage | +7.5% | +10% | +12.5% | +15% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_combataxe_p2_infinite_melee_cleave_on_weakspot_kill`:

- `conditional_keywords[1]`: melee_infinite_cleave_on_headshot
- `conditional_stat_buffs.melee_weakspot_damage`: 0.5
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `stat_buffs.melee_weakspot_damage`: 0.075 / 0.1 / 0.125 / 0.15  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_combataxe_p2_infinite_melee_cleave_on_weakspot_kill`
Template as defined in the game files (before any tier override):

- `class_name` = buff
- `conditional_keywords[1]` = melee_infinite_cleave_on_headshot
- `conditional_stat_buffs.melee_weakspot_damage` = 0.5
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `hide_icon_in_hud` = true
- `predicted` = false

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.melee_weakspot_damage` | 0.075 | 0.1 | 0.125 | 0.15 |

---

## Decimator

- Item: `content/items/traits/bespoke_combataxe_p2/chained_hits_increases_power`
- Trait template: `weapon_trait_bespoke_combataxe_p2_chained_hits_increases_power`
- Mechanism: `adds a child stack on on_sweep_finish`, `triggered by on_sweep_finish`, `weapon_trait_activated_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Continuously chaining more than 2 attacks gives +2% Power. Stacks 10 times.
- Tier 2: Continuously chaining more than 2 attacks gives +3% Power. Stacks 10 times.
- Tier 3: Continuously chaining more than 2 attacks gives +4% Power. Stacks 10 times.
- Tier 4: Continuously chaining more than 2 attacks gives +5% Power. Stacks 10 times.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| power_level | +2% | +3% | +4% | +5% |
| stacks | 10 | 10 | 10 | 10 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_combataxe_p2_chained_hits_increases_power_parent`:

- `add_child_proc_events.on_sweep_finish`: 1
- `child_buff_template`: weapon_trait_bespoke_combataxe_p2_chained_hits_increases_power_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 10
- `proc_events.on_sweep_finish`: 1
- `stacks_to_remove`: 10
- `stat_buffs.melee_power_level_modifier`: 0.02 / 0.03 / 0.04 / 0.05  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_combataxe_p2_chained_hits_increases_power_parent`
Template as defined in the game files (before any tier override):

- `active_proc_func.on_sweep_finish` = function ([source](functions.md#f-base_weapon_trait_buff_templates-147))
- `add_child_proc_events.on_sweep_finish` = 1
- `child_buff_template` = weapon_trait_bespoke_combataxe_p2_chained_hits_increases_power_child
- `child_duration` = 2
- `class_name` = weapon_trait_activated_parent_proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks` = 10
- `predicted` = false
- `proc_events.on_sweep_finish` = 1
- `reset_update_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-60))
- `stack_offset` = -1
- `stacks_to_remove` = 10
- `start_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-52))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.melee_power_level_modifier` | 0.02 | 0.03 | 0.04 | 0.05 |

Tier overrides that are the same on every tier:

- `max_stacks` = 10

---

## Headtaker

- Item: `content/items/traits/bespoke_combataxe_p2/increase_power_on_hit`
- Trait template: `weapon_trait_bespoke_combataxe_p2_increase_power_on_hit`
- Mechanism: `adds a child stack on on_hit`, `triggered by on_hit`, `weapon_trait_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +3.5% Strength for 3.5s on Hit. Stacks 5 times.
- Tier 2: +4% Strength for 3.5s on Hit. Stacks 5 times.
- Tier 3: +4.5% Strength for 3.5s on Hit. Stacks 5 times.
- Tier 4: +5% Strength for 3.5s on Hit. Stacks 5 times.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| power_level | +3.5% | +4% | +4.5% | +5% |
| stacks | 5 | 5 | 5 | 5 |
| time | 3.5 | 3.5 | 3.5 | 3.5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_combataxe_p2_increase_power_on_hit_parent`:

- `add_child_proc_events.on_hit`: 1
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `child_buff_template`: weapon_trait_bespoke_combataxe_p2_increase_power_on_hit_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1
- `stacks_to_remove`: 5
- `stat_buffs.melee_power_level_modifier`: 0.035 / 0.04 / 0.045 / 0.05  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_combataxe_p2_increase_power_on_hit_parent`
Template as defined in the game files (before any tier override):

- `add_child_proc_events.on_hit` = 1
- `allow_proc_while_active` = true
- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `child_buff_template` = weapon_trait_bespoke_combataxe_p2_increase_power_on_hit_child
- `child_duration` = 3.5
- `class_name` = weapon_trait_parent_proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_hit` = 1
- `stacks_to_remove` = 5

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.melee_power_level_modifier` | 0.035 | 0.04 | 0.045 | 0.05 |

---

## Limbsplitter

- Item: `content/items/traits/bespoke_combataxe_p2/power_bonus_on_first_attack`
- Trait template: `weapon_trait_bespoke_combataxe_p2_power_bonus_on_first_attack`
- Mechanism: `triggered by on_hit`, `weapon_trait_proc_conditional_switch_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +60% Strength on your First Attack every 5 seconds.
- Tier 2: +60% Strength on your First Attack every 4.5 seconds.
- Tier 3: +60% Strength on your First Attack every 4 seconds.
- Tier 4: +60% Strength on your First Attack every 3.5 seconds.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| cooldown | 5 | 4.5 | 4 | 3.5 |
| power_level | +60% | +60% | +60% | +60% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_combataxe_p2_power_bonus_on_first_attack`:

- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_switch_stat_buffs_func`: function ([source](functions.md#f-base_weapon_trait_buff_templates-965))
- `proc_events.on_hit`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_combataxe_p2_power_bonus_on_first_attack`
Template as defined in the game files (before any tier override):

- `always_show_in_hud` = true
- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `class_name` = weapon_trait_proc_conditional_switch_buff
- `conditional_hud_data[1].force_negative_frame` = false
- `conditional_hud_data[1].is_active` = true
- `conditional_hud_data[2].force_negative_frame` = false
- `conditional_hud_data[2].is_active` = false
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_switch_stat_buffs[1].melee_power_level_modifier` = 0.6
- `conditional_switch_stat_buffs_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-965))
- `duration_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-984))
- `force_predicted_proc` = true
- `no_power_duration` = 5
- `predicted` = false
- `proc_events.on_hit` = 1
- `proc_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-941))
- `show_in_hud_if_slot_is_wielded` = true
- `start_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-949))
- `update_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-956))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `no_power_duration` | 5 | 4.5 | 4 | 3.5 |

Tier overrides that are the same on every tier:

- `conditional_switch_stat_buffs[1].melee_power_level_modifier` = 0.6

---

## Mighty Blow

- Item: `content/items/traits/bespoke_combataxe_p2/guaranteed_stagger_on_critical_hit`
- Trait template: none. The exported item list has this blessing, but this checkout of the game source has no template for it (the source can lag the live game, or the item is retired). Its numbers cannot be listed; the description is shown as the game stores it.

> Guaranteed Stagger (Next Attack) on Critical Hit.

---

## Relentless Strikes

- Item: `content/items/traits/bespoke_combataxe_p2/power_bonus_on_same_enemy_attacks`
- Trait template: `weapon_trait_bespoke_combataxe_p2_consecutive_melee_hits_same_target_increases_melee_power` (paired by placeholders and 4 families, because the item list does not name its template: check the numbers in game)
- Mechanism: `triggered by on_hit`, `weapon_trait_target_number_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +4% Strength for 2s on Hit (Same Enemy). Stacks 5 times.
- Tier 2: +6% Strength for 2s on Hit (Same Enemy). Stacks 5 times.
- Tier 3: +8% Strength for 2s on Hit (Same Enemy). Stacks 5 times.
- Tier 4: +10% Strength for 2s on Hit (Same Enemy). Stacks 5 times.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| power_level | +4% | +6% | +8% | +10% |
| stacks | 5 | 5 | 5 | 5 |
| time | 2 | 2 | 2 | 2 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_combataxe_p2_consecutive_melee_hits_same_target_increases_melee_power_parent`:

- `check_proc_func`: `check_proc_functions.on_item_match` ([source](functions.md#h-check_proc_functions-on_item_match))
- `child_buff_template`: weapon_trait_bespoke_combataxe_p2_consecutive_melee_hits_same_target_increases_melee_power_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1
- `stacks_to_remove`: 0
- `stat_buffs.melee_power_level_modifier`: 0.04 / 0.06 / 0.08 / 0.1  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_combataxe_p2_consecutive_melee_hits_same_target_increases_melee_power_parent`
Template as defined in the game files (before any tier override):

- `allow_proc_while_active` = true
- `check_proc_func` = `check_proc_functions.on_item_match` ([source](functions.md#h-check_proc_functions-on_item_match))
- `child_buff_template` = weapon_trait_bespoke_combataxe_p2_consecutive_melee_hits_same_target_increases_melee_power_child
- `child_duration` = 2
- `class_name` = weapon_trait_target_number_parent_proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_hit` = 1
- `proc_func` = `buff_utils.consecutive_hits_same_target_proc_func` ([source](functions.md#h-buff_utils-consecutive_hits_same_target_proc_func))
- `stacks_to_remove` = 0

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.melee_power_level_modifier` | 0.04 | 0.06 | 0.08 | 0.1 |

Tier overrides that are the same on every tier:

- `child_duration` = 2

---

## Riposte

- Item: `content/items/traits/bespoke_combataxe_p2/dodge_grants_crit_chance`
- Trait template: none. The exported item list has this blessing, but this checkout of the game source has no template for it (the source can lag the live game, or the item is retired). Its numbers cannot be listed; the description is shown as the game stores it.

> <crit_chance> Critical Chance for <time>s on successful Dodge.

---

## Shred

- Item: `content/items/traits/bespoke_combataxe_p2/chained_hits_increases_crit_chance`
- Trait template: `weapon_trait_bespoke_combataxe_p2_chained_hits_increases_crit_chance`
- Mechanism: `adds a child stack on on_sweep_finish`, `triggered by on_sweep_finish`, `weapon_trait_activated_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +2.5% Bonus Critical Chance on Chained Hit. Stacks 5 times.
- Tier 2: +3% Bonus Critical Chance on Chained Hit. Stacks 5 times.
- Tier 3: +3.5% Bonus Critical Chance on Chained Hit. Stacks 5 times.
- Tier 4: +4% Bonus Critical Chance on Chained Hit. Stacks 5 times.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| crit_chance | +2.5% | +3% | +3.5% | +4% |
| stacks | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_combataxe_p2_chained_hits_increases_crit_chance_parent`:

- `add_child_proc_events.on_sweep_finish`: 1
- `child_buff_template`: weapon_trait_bespoke_combataxe_p2_chained_hits_increases_crit_chance_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 5
- `proc_events.on_sweep_finish`: 1
- `stacks_to_remove`: 5
- `stat_buffs.critical_strike_chance`: 0.025 / 0.03 / 0.035 / 0.04  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_combataxe_p2_chained_hits_increases_crit_chance_parent`
Template as defined in the game files (before any tier override):

- `active_proc_func.on_sweep_finish` = function ([source](functions.md#f-base_weapon_trait_buff_templates-113))
- `add_child_proc_events.on_sweep_finish` = 1
- `child_buff_template` = weapon_trait_bespoke_combataxe_p2_chained_hits_increases_crit_chance_child
- `child_duration` = 3.5
- `class_name` = weapon_trait_activated_parent_proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks` = 5
- `predicted` = false
- `proc_events.on_sweep_finish` = 1
- `reset_update_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-60))
- `stack_offset` = -1
- `stacks_to_remove` = 5
- `start_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-52))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.critical_strike_chance` | 0.025 | 0.03 | 0.035 | 0.04 |

---

## Slaughter Spree

- Item: `content/items/traits/bespoke_combataxe_p2/guaranteed_melee_crit_after_crit_weakspot_kill`
- Trait template: `weapon_trait_bespoke_combataxe_p2_guaranteed_melee_crit_after_crit_weakspot_kill`
- Mechanism: `proc_buff`, `triggered by on_kill`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: +40% Critical Chance (Next Melee Attack) on Weak Spot Critical Hit Kill.
- Tier 2: +60% Critical Chance (Next Melee Attack) on Weak Spot Critical Hit Kill.
- Tier 3: +80% Critical Chance (Next Melee Attack) on Weak Spot Critical Hit Kill.
- Tier 4: +100% Critical Chance (Next Melee Attack) on Weak Spot Critical Hit Kill.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| crit_chance | +40% | +60% | +80% | +100% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_combataxe_p2_guaranteed_melee_crit_after_crit_weakspot_kill`:

- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_kill`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_combataxe_p2_guaranteed_melee_crit_after_crit_weakspot_kill`
Template as defined in the game files (before any tier override):

- `buff_data.internal_buff_name` = weapon_trait_bespoke_combataxe_p2_guaranteed_melee_crit_after_crit_weakspot_kill_effect_percentage
- `buff_data.num_stacks_on_proc` = 1
- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_kill` = 1
- `proc_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1026))
- `start_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1020))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `buff_data.num_stacks_on_proc` | 4 | 6 | 8 | 10 |

---
