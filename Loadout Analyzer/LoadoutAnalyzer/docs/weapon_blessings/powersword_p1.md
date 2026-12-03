# powersword_p1

Kind: melee. Weapons in the game files: `powersword_p1_m1`, `powersword_p1_m2` (Munitorum Mk VI Power Sword).

10 blessings. Tier 1 is the base value and tier 4 the maximum. Weapon names are only known for weapons in `loadouts.json`.

## Bladed Momentum

- Item: `content/items/traits/bespoke_powersword_p1/stacking_rending_on_cleave`
- Trait template: none. The exported item list has this blessing, but this checkout of the game source has no template for it (the source can lag the live game, or the item is retired). Its numbers cannot be listed; the description is shown as the game stores it.

> Hitting multiple enemies in one sweep gives <rending> Melee Rending for <time> seconds. Stacks <stacks> times.

---

## Brutal Momentum

- Item: `content/items/traits/bespoke_powersword_p1/infinite_melee_cleave_on_weakspot_kill`
- Trait template: `weapon_trait_bespoke_powersword_p1_infinite_melee_cleave_on_weakspot_kill`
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

Buff `weapon_trait_bespoke_powersword_p1_infinite_melee_cleave_on_weakspot_kill`:

- `conditional_keywords[1]`: melee_infinite_cleave_on_headshot
- `conditional_stat_buffs.melee_weakspot_damage`: 0.5
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `stat_buffs.melee_weakspot_damage`: 0.075 / 0.1 / 0.125 / 0.15  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_powersword_p1_infinite_melee_cleave_on_weakspot_kill`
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

## Exploit Weakness

- Item: `content/items/traits/bespoke_powersword_p1/weakspot_bonus_on_activated_attacks`
- Trait template: none. The exported item list has this blessing, but this checkout of the game source has no template for it (the source can lag the live game, or the item is retired). Its numbers cannot be listed; the description is shown as the game stores it.

> <damage> Damage on Weak Spot Special Action Hit.

---

## Power Cycler

- Item: `content/items/traits/bespoke_powersword_p1/extended_activation_duration_on_chained_attacks`
- Trait template: `weapon_trait_bespoke_powersword_p1_extended_activation_duration_on_chained_attacks`
- Mechanism: `stepped_stat_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: 1 Extra Chained Energised Hits and 2.5% Impact on Energised Hits.
- Tier 2: 1 Extra Chained Energised Hits and 5% Impact on Energised Hits.
- Tier 3: 2 Extra Chained Energised Hits and 7.5% Impact on Energised Hits.
- Tier 4: 2 Extra Chained Energised Hits and 10% Impact on Energised Hits.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| extra_hits | 1 | 1 | 2 | 2 |
| stagger | 2.5% | 5% | 7.5% | 10% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_powersword_p1_extended_activation_duration_on_chained_attacks`:

- `conditional_stat_buffs.melee_impact_modifier`: 0.025
- `conditional_stat_buffs.weapon_special_max_activations`: 1
- `conditional_stat_buffs_func`: `conditional_functions.all()` ([source](functions.md#h-conditional_functions-all))
- `conditional_stepped_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `stat_buffs.melee_impact_modifier`: 0.025 / 0.05 / 0.075 / 0.1  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_powersword_p1_extended_activation_duration_on_chained_attacks`
Template as defined in the game files (before any tier override):

- `bonus_step_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1281))
- `buff_data.extra_hits_max` = 2
- `class_name` = stepped_stat_buff
- `conditional_stat_buffs.melee_impact_modifier` = 0.025
- `conditional_stat_buffs.weapon_special_max_activations` = 1
- `conditional_stat_buffs_func` = `conditional_functions.all()` ([source](functions.md#h-conditional_functions-all))
- `conditional_stepped_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks` = 1
- `min_max_step_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1272))
- `predicted` = false
- `stack_offset` = -1
- `start_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1260))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `buff_data.extra_hits_max` | 1 | 1 | 2 | 2 |
| `stat_buffs.melee_impact_modifier` | 0.025 | 0.05 | 0.075 | 0.1 |

---

## Rampage

- Item: `content/items/traits/bespoke_powersword_p1/increased_melee_damage_on_multiple_hits`
- Trait template: `weapon_trait_bespoke_powersword_p1_increased_melee_damage_on_multiple_hits`
- Mechanism: `proc_buff`, `triggered by on_hit`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Hitting at least 3 enemies with an attack, increases your damage by +24% for 3.5 seconds.
- Tier 2: Hitting at least 3 enemies with an attack, increases your damage by +28% for 3.5 seconds.
- Tier 3: Hitting at least 3 enemies with an attack, increases your damage by +32% for 3.5 seconds.
- Tier 4: Hitting at least 3 enemies with an attack, increases your damage by +36% for 3.5 seconds.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| damage | +24% | +28% | +32% | +36% |
| multiple_hit | 3 | 3 | 3 | 3 |
| time | 3.5 | 3.5 | 3.5 | 3.5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_powersword_p1_increased_melee_damage_on_multiple_hits`:

- `active_duration`: 3.5
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1
- `proc_stat_buffs.melee_power_level_modifier`: 0.5
- `stat_buffs.melee_power_level_modifier`: 0.24 / 0.28 / 0.32 / 0.36  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_powersword_p1_increased_melee_damage_on_multiple_hits`
Template as defined in the game files (before any tier override):

- `active_duration` = 3
- `allow_proc_while_active` = true
- `buff_data.required_num_hits` = 3
- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_hit` = 1
- `proc_stat_buffs.melee_power_level_modifier` = 0.5

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.melee_power_level_modifier` | 0.24 | 0.28 | 0.32 | 0.36 |

Tier overrides that are the same on every tier:

- `active_duration` = 3.5

---

## Slaughterer

- Item: `content/items/traits/bespoke_powersword_p1/increase_power_on_kill`
- Trait template: `weapon_trait_bespoke_powersword_p1_increase_power_on_kill`
- Mechanism: `adds a child stack on on_kill`, `triggered by on_kill`, `weapon_trait_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +5% Strength for 4.5s on Kill. Stacks 5 times.
- Tier 2: +6% Strength for 4.5s on Kill. Stacks 5 times.
- Tier 3: +7% Strength for 4.5s on Kill. Stacks 5 times.
- Tier 4: +8% Strength for 4.5s on Kill. Stacks 5 times.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| power_level | +5% | +6% | +7% | +8% |
| stacks | 5 | 5 | 5 | 5 |
| time | 4.5 | 4.5 | 4.5 | 4.5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_powersword_p1_increase_power_on_kill_parent`:

- `add_child_proc_events.on_kill`: 1
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `child_buff_template`: weapon_trait_bespoke_powersword_p1_increase_power_on_kill_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_kill`: 1
- `stacks_to_remove`: 5
- `stat_buffs.power_level_modifier`: 0.05 / 0.06 / 0.07 / 0.08  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_powersword_p1_increase_power_on_kill_parent`
Template as defined in the game files (before any tier override):

- `add_child_proc_events.on_kill` = 1
- `allow_proc_while_active` = true
- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `child_buff_template` = weapon_trait_bespoke_powersword_p1_increase_power_on_kill_child
- `child_duration` = 4.5
- `class_name` = weapon_trait_parent_proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_kill` = 1
- `stacks_to_remove` = 5

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.power_level_modifier` | 0.05 | 0.06 | 0.07 | 0.08 |

---

## Sunder

- Item: `content/items/traits/bespoke_powersword_p1/infinite_armor_cleave_on_activated_attacks`
- Trait template: `weapon_trait_bespoke_powersword_p1_pass_past_armor_on_weapon_special` (paired by placeholders and 2 families, because the item list does not name its template: check the numbers in game)
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Increased Cleave and +5% Heavy Melee Attack Damage on Energised Attacks.
- Tier 2: Increased Cleave and +10% Heavy Melee Attack Damage on Energised Attacks.
- Tier 3: Increased Cleave and +15% Heavy Melee Attack Damage on Energised Attacks.
- Tier 4: Increased Cleave and +20% Heavy Melee Attack Damage on Energised Attacks.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| heavy_damage | +5% | +10% | +15% | +20% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_powersword_p1_pass_past_armor_on_weapon_special`:

- `conditional_keywords[1]`: use_reduced_hit_mass
- `conditional_keywords[2]`: ignore_armor_aborts_attack
- `conditional_stat_buffs.melee_heavy_damage`: 0.05
- `conditional_stat_buffs_func`: `conditional_functions.all()` ([source](functions.md#h-conditional_functions-all))
- `stat_buffs.melee_heavy_damage`: 0.05 / 0.1 / 0.15 / 0.2  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_powersword_p1_pass_past_armor_on_weapon_special`
Template as defined in the game files (before any tier override):

- `class_name` = buff
- `conditional_keywords[1]` = use_reduced_hit_mass
- `conditional_keywords[2]` = ignore_armor_aborts_attack
- `conditional_stat_buffs.melee_heavy_damage` = 0.05
- `conditional_stat_buffs_func` = `conditional_functions.all()` ([source](functions.md#h-conditional_functions-all))
- `predicted` = false

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.melee_heavy_damage` | 0.05 | 0.1 | 0.15 | 0.2 |

---

## Supercharge

- Item: `content/items/traits/bespoke_powersword_p1/armor_rend_on_activated_attacks`
- Trait template: `weapon_trait_bespoke_powersword_p1_targets_receive_rending_debuff_on_weapon_special_attacks` (paired by a name alias, because the item list does not name its template: check the numbers in game)
- Mechanism: `proc_buff`, `triggered by on_hit`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: 1 stacks of Brittleness on Energised Hit.
- Tier 2: 2 stacks of Brittleness on Energised Hit.
- Tier 3: 3 stacks of Brittleness on Energised Hit.
- Tier 4: 4 stacks of Brittleness on Energised Hit.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| max_stacks | 16 | 16 | 16 | 16 |
| rend | 1 | 2 | 3 | 4 |
| rending | +2.5% | +2.5% | +2.5% | +2.5% |
| time | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_powersword_p1_targets_receive_rending_debuff_on_weapon_special_attacks`:

- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_powersword_p1_targets_receive_rending_debuff_on_weapon_special_attacks`
Template as defined in the game files (before any tier override):

- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_hit` = 1
- `proc_func` = `buff_utils.add_debuff_on_hit_proc` ([source](functions.md#h-buff_utils-add_debuff_on_hit_proc))
- `start_func` = `buff_utils.add_debuff_on_hit_start` ([source](functions.md#h-buff_utils-add_debuff_on_hit_start))
- `target_buff_data.internal_buff_name` = rending_debuff
- `target_buff_data.max_stacks` = 31
- `target_buff_data.num_stacks_on_proc` = 1

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `target_buff_data.num_stacks_on_proc` | 1 | 2 | 3 | 4 |

---

## Thrust

- Item: `content/items/traits/bespoke_powersword_p1/power_bonus_based_on_charge_time`
- Trait template: `weapon_trait_bespoke_powersword_p1_windup_increases_power` (paired by placeholders and 15 families, because the item list does not name its template: check the numbers in game)
- Mechanism: `adds a child stack on on_windup_trigger`, `triggered by on_action_start`, `triggered by on_sweep_finish`, `triggered by on_wield`, `triggered by on_windup_trigger`, `weapon_trait_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Up to +5% Strength based on the charge time of your heavy attacks. Stacks 3 times.
- Tier 2: Up to +10% Strength based on the charge time of your heavy attacks. Stacks 3 times.
- Tier 3: Up to +15% Strength based on the charge time of your heavy attacks. Stacks 3 times.
- Tier 4: Up to +20% Strength based on the charge time of your heavy attacks. Stacks 3 times.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| power_level | +5% | +10% | +15% | +20% |
| stacks | 3 | 3 | 3 | 3 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_powersword_p1_windup_increases_power_parent`:

- `add_child_proc_events.on_windup_trigger`: 1
- `child_buff_template`: weapon_trait_bespoke_powersword_p1_windup_increases_power_child
- `clear_child_stacks_proc_events.on_action_start`: true
- `clear_child_stacks_proc_events.on_sweep_finish`: true
- `clear_child_stacks_proc_events.on_wield`: true
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 3
- `proc_events.on_action_start`: 1
- `proc_events.on_sweep_finish`: 1
- `proc_events.on_wield`: 1
- `proc_events.on_windup_trigger`: 1
- `specific_check_proc_funcs.on_action_start`: function ([source](functions.md#f-base_weapon_trait_buff_templates-1314))
- `specific_check_proc_funcs.on_windup_trigger`: function ([source](functions.md#f-base_weapon_trait_buff_templates-1311))
- `stacks_to_remove`: 3
- `stat_buffs.melee_power_level_modifier`: 0.05 / 0.1 / 0.15 / 0.2  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_powersword_p1_windup_increases_power_parent`
Template as defined in the game files (before any tier override):

- `add_child_proc_events.on_windup_trigger` = 1
- `allow_proc_while_active` = true
- `child_buff_template` = weapon_trait_bespoke_powersword_p1_windup_increases_power_child
- `class_name` = weapon_trait_parent_proc_buff
- `clear_child_stacks_proc_events.on_action_start` = true
- `clear_child_stacks_proc_events.on_sweep_finish` = true
- `clear_child_stacks_proc_events.on_wield` = true
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks` = 3
- `predicted` = false
- `proc_events.on_action_start` = 1
- `proc_events.on_sweep_finish` = 1
- `proc_events.on_wield` = 1
- `proc_events.on_windup_trigger` = 1
- `show_in_hud_if_slot_is_wielded` = true
- `specific_check_proc_funcs.on_action_start` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1314))
- `specific_check_proc_funcs.on_windup_trigger` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1311))
- `stack_offset` = -1
- `stacks_to_remove` = 3

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.melee_power_level_modifier` | 0.05 | 0.1 | 0.15 | 0.2 |

---

## Wrath

- Item: `content/items/traits/bespoke_powersword_p1/chained_hits_increases_cleave`
- Trait template: `weapon_trait_bespoke_powersword_p1_chained_hits_increases_melee_cleave` (paired by placeholders and 10 families, because the item list does not name its template: check the numbers in game)
- Mechanism: `adds a child stack on on_sweep_finish`, `triggered by on_sweep_finish`, `weapon_trait_activated_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +35% Cleave on Hit. Stacks 5 times.
- Tier 2: +40% Cleave on Hit. Stacks 5 times.
- Tier 3: +45% Cleave on Hit. Stacks 5 times.
- Tier 4: +50% Cleave on Hit. Stacks 5 times.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| cleave | +35% | +40% | +45% | +50% |
| stacks | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_powersword_p1_chained_hits_increases_melee_cleave_parent`:

- `add_child_proc_events.on_sweep_finish`: 1
- `child_buff_template`: weapon_trait_bespoke_powersword_p1_chained_hits_increases_melee_cleave_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 5
- `proc_events.on_sweep_finish`: 1
- `stacks_to_remove`: 5
- `stat_buffs.max_hit_mass_attack_modifier`: 0.35 / 0.4 / 0.45 / 0.5  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_powersword_p1_chained_hits_increases_melee_cleave_parent`
Template as defined in the game files (before any tier override):

- `active_proc_func.on_sweep_finish` = function ([source](functions.md#f-base_weapon_trait_buff_templates-79))
- `add_child_proc_events.on_sweep_finish` = 1
- `child_buff_template` = weapon_trait_bespoke_powersword_p1_chained_hits_increases_melee_cleave_child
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
| `stat_buffs.max_hit_mass_attack_modifier` | 0.35 | 0.4 | 0.45 | 0.5 |

---
