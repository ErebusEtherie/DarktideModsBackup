# combataxe_p3

Kind: melee. Weapons in the game files: `combataxe_p3_m1` (Standard-issue Munitorum Sapper Shovel), `combataxe_p3_m2`, `combataxe_p3_m3`.

10 blessings. Tier 1 is the base value and tier 4 the maximum. Weapon names are only known for weapons in `loadouts.json`.

## All or Nothing

- Item: `content/items/traits/bespoke_combataxe_p3/power_bonus_scaled_on_stamina`
- Trait template: `weapon_trait_bespoke_combataxe_p3_power_bonus_scaled_on_stamina`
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

Buff `weapon_trait_bespoke_combataxe_p3_power_bonus_scaled_on_stamina`:

- `conditional_stat_buffs.melee_power_level_modifier`: 0.05 / 0.06 / 0.07 / 0.08  (tier 1 / 2 / 3 / 4)
- `conditional_stat_buffs.power_level_modifier`: 0.1
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_combataxe_p3_power_bonus_scaled_on_stamina`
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

## Decimator

- Item: `content/items/traits/bespoke_combataxe_p3/chained_hits_increases_power`
- Trait template: `weapon_trait_bespoke_combataxe_p3_chained_hits_increases_power`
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

Buff `weapon_trait_bespoke_combataxe_p3_chained_hits_increases_power_parent`:

- `add_child_proc_events.on_sweep_finish`: 1
- `child_buff_template`: weapon_trait_bespoke_combataxe_p3_chained_hits_increases_power_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 10
- `proc_events.on_sweep_finish`: 1
- `stacks_to_remove`: 10
- `stat_buffs.melee_power_level_modifier`: 0.02 / 0.03 / 0.04 / 0.05  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_combataxe_p3_chained_hits_increases_power_parent`
Template as defined in the game files (before any tier override):

- `active_proc_func.on_sweep_finish` = function ([source](functions.md#f-base_weapon_trait_buff_templates-147))
- `add_child_proc_events.on_sweep_finish` = 1
- `child_buff_template` = weapon_trait_bespoke_combataxe_p3_chained_hits_increases_power_child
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

## Hammerblow

- Item: `content/items/traits/bespoke_combataxe_p3/stacking_increase_impact_on_hit`
- Trait template: `weapon_trait_bespoke_combataxe_p3_stacking_increase_impact_on_hit`
- Mechanism: `adds a child stack on on_hit`, `triggered by on_hit`, `weapon_trait_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +19% Impact for 3.5s on Hit. Stacks 5 times.
- Tier 2: +21% Impact for 3.5s on Hit. Stacks 5 times.
- Tier 3: +23% Impact for 3.5s on Hit. Stacks 5 times.
- Tier 4: +25% Impact for 3.5s on Hit. Stacks 5 times.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| impact | +19% | +21% | +23% | +25% |
| stacks | 5 | 5 | 5 | 5 |
| time | 3.5 | 3.5 | 3.5 | 3.5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_combataxe_p3_stacking_increase_impact_on_hit_parent`:

- `add_child_proc_events.on_hit`: 1
- `check_proc_func`: `check_proc_functions.on_item_match` ([source](functions.md#h-check_proc_functions-on_item_match))
- `child_buff_template`: weapon_trait_bespoke_combataxe_p3_stacking_increase_impact_on_hit_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1
- `stacks_to_remove`: 5
- `stat_buffs.melee_impact_modifier`: 0.19 / 0.21 / 0.23 / 0.25  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_combataxe_p3_stacking_increase_impact_on_hit_parent`
Template as defined in the game files (before any tier override):

- `add_child_proc_events.on_hit` = 1
- `allow_proc_while_active` = true
- `check_proc_func` = `check_proc_functions.on_item_match` ([source](functions.md#h-check_proc_functions-on_item_match))
- `child_buff_template` = weapon_trait_bespoke_combataxe_p3_stacking_increase_impact_on_hit_child
- `child_duration` = 3.5
- `class_name` = weapon_trait_parent_proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_hit` = 1
- `stacks_to_remove` = 5

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.melee_impact_modifier` | 0.19 | 0.21 | 0.23 | 0.25 |

Tier overrides that are the same on every tier:

- `child_duration` = 3.5

---

## Limbsplitter

- Item: `content/items/traits/bespoke_combataxe_p3/power_bonus_on_first_attack`
- Trait template: `weapon_trait_bespoke_combataxe_p3_power_bonus_on_first_attack`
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

Buff `weapon_trait_bespoke_combataxe_p3_power_bonus_on_first_attack`:

- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_switch_stat_buffs_func`: function ([source](functions.md#f-base_weapon_trait_buff_templates-965))
- `proc_events.on_hit`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_combataxe_p3_power_bonus_on_first_attack`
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

## Skullcrusher

- Item: `content/items/traits/bespoke_combataxe_p3/staggered_targets_receive_increased_damage_debuff`
- Trait template: `weapon_trait_bespoke_combataxe_p3_staggered_targets_receive_increased_damage_debuff`
- Mechanism: `proc_buff`, `triggered by on_hit`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: Target receives 1 Stack(s) of +10% Damage if already Staggered. Lasts 5s.
- Tier 2: Target receives 2 Stack(s) of +10% Damage if already Staggered. Lasts 5s.
- Tier 3: Target receives 3 Stack(s) of +10% Damage if already Staggered. Lasts 5s.
- Tier 4: Target receives 4 Stack(s) of +10% Damage if already Staggered. Lasts 5s.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| damage | +10% | +10% | +10% | +10% |
| stacks | 1 | 2 | 3 | 4 |
| time | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_combataxe_p3_staggered_targets_receive_increased_damage_debuff`:

- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_combataxe_p3_staggered_targets_receive_increased_damage_debuff`
Template as defined in the game files (before any tier override):

- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_hit` = 1
- `proc_func` = `buff_utils.add_debuff_on_hit_proc` ([source](functions.md#h-buff_utils-add_debuff_on_hit_proc))
- `start_func` = `buff_utils.add_debuff_on_hit_start` ([source](functions.md#h-buff_utils-add_debuff_on_hit_start))
- `target_buff_data.internal_buff_name` = increase_damage_received_while_staggered
- `target_buff_data.max_stacks` = 31
- `target_buff_data.num_stacks_on_proc` = 1

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `target_buff_data.num_stacks_on_proc` | 1 | 2 | 3 | 4 |

---

## Take a Swing

- Item: `content/items/traits/bespoke_combataxe_p3/increased_weakspot_damage_on_push`
- Trait template: `weapon_trait_bespoke_combataxe_p3_increased_weakspot_damage_on_push`
- Mechanism: `proc_buff`, `triggered by on_push_finish`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +45% Weak Spot Damage for 3 seconds on Pushing Enemies.
- Tier 2: +50% Weak Spot Damage for 3 seconds on Pushing Enemies.
- Tier 3: +55% Weak Spot Damage for 3 seconds on Pushing Enemies.
- Tier 4: +60% Weak Spot Damage for 3 seconds on Pushing Enemies.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| damage | +45% | +50% | +55% | +60% |
| time | 3 | 3 | 3 | 3 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_combataxe_p3_increased_weakspot_damage_on_push`:

- `active_duration`: 3
- `check_proc_func`: function ([source](functions.md#f-weapon_traits_bespoke_combataxe_p3_buff_templates-42))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_push_finish`: 1
- `proc_stat_buffs.weakspot_damage`: 0.45 / 0.5 / 0.55 / 0.6  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_combataxe_p3_increased_weakspot_damage_on_push`
Template as defined in the game files (before any tier override):

- `active_duration` = 3
- `allow_proc_while_active` = true
- `check_proc_func` = function ([source](functions.md#f-weapon_traits_bespoke_combataxe_p3_buff_templates-42))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_push_finish` = 1
- `proc_stat_buffs.weakspot_damage` = 0.01

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `proc_stat_buffs.weakspot_damage` | 0.45 | 0.5 | 0.55 | 0.6 |

---

## Thrust

- Item: `content/items/traits/bespoke_combataxe_p3/power_bonus_based_on_charge_time`
- Trait template: `weapon_trait_bespoke_combataxe_p3_windup_increases_power` (paired by placeholders and 15 families, because the item list does not name its template: check the numbers in game)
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

Buff `weapon_trait_bespoke_combataxe_p3_windup_increases_power_parent`:

- `add_child_proc_events.on_windup_trigger`: 1
- `child_buff_template`: weapon_trait_bespoke_combataxe_p3_windup_increases_power_child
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

#### Buff `weapon_trait_bespoke_combataxe_p3_windup_increases_power_parent`
Template as defined in the game files (before any tier override):

- `add_child_proc_events.on_windup_trigger` = 1
- `allow_proc_while_active` = true
- `child_buff_template` = weapon_trait_bespoke_combataxe_p3_windup_increases_power_child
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

## Thunderstrike

- Item: `content/items/traits/bespoke_combataxe_p3/staggered_targets_receive_increased_stagger_debuff`
- Trait template: `weapon_trait_bespoke_combataxe_p3_staggered_targets_receive_increased_stagger_debuff`
- Mechanism: `proc_buff`, `triggered by on_hit`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: Target receives 1 Stack(s) of +10% Impact if already Staggered. Lasts 5s.
- Tier 2: Target receives 2 Stack(s) of +10% Impact if already Staggered. Lasts 5s.
- Tier 3: Target receives 3 Stack(s) of +10% Impact if already Staggered. Lasts 5s.
- Tier 4: Target receives 4 Stack(s) of +10% Impact if already Staggered. Lasts 5s.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| impact | +10% | +10% | +10% | +10% |
| stacks | 1 | 2 | 3 | 4 |
| time | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_combataxe_p3_staggered_targets_receive_increased_stagger_debuff`:

- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_combataxe_p3_staggered_targets_receive_increased_stagger_debuff`
Template as defined in the game files (before any tier override):

- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_hit` = 1
- `proc_func` = `buff_utils.add_debuff_on_hit_proc` ([source](functions.md#h-buff_utils-add_debuff_on_hit_proc))
- `start_func` = `buff_utils.add_debuff_on_hit_start` ([source](functions.md#h-buff_utils-add_debuff_on_hit_start))
- `target_buff_data.internal_buff_name` = increase_impact_received_while_staggered
- `target_buff_data.max_stacks` = 31
- `target_buff_data.num_stacks_on_proc` = 1

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `target_buff_data.num_stacks_on_proc` | 1 | 2 | 3 | 4 |

---

## Trauma

- Item: `content/items/traits/bespoke_combataxe_p3/consecutive_hits_increases_stagger`
- Trait template: `weapon_trait_bespoke_combataxe_p3_consecutive_hits_increases_stagger`
- Mechanism: `triggered by on_hit`, `weapon_trait_target_number_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +14% Impact for 2 seconds on Repeated Hit. Stacks 5 times.
- Tier 2: +16% Impact for 2 seconds on Repeated Hit. Stacks 5 times.
- Tier 3: +18% Impact for 2 seconds on Repeated Hit. Stacks 5 times.
- Tier 4: +20% Impact for 2 seconds on Repeated Hit. Stacks 5 times.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| impact | +14% | +16% | +18% | +20% |
| stacks | 5 | 5 | 5 | 5 |
| time | 2 | 2 | 2 | 2 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_combataxe_p3_consecutive_hits_increases_stagger_parent`:

- `check_proc_func`: `check_proc_functions.on_item_match` ([source](functions.md#h-check_proc_functions-on_item_match))
- `child_buff_template`: weapon_trait_bespoke_combataxe_p3_consecutive_hits_increases_stagger_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1
- `stacks_to_remove`: 0
- `stat_buffs.melee_impact_modifier`: 0.14 / 0.16 / 0.18 / 0.2  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_combataxe_p3_consecutive_hits_increases_stagger_parent`
Template as defined in the game files (before any tier override):

- `allow_proc_while_active` = true
- `check_proc_func` = `check_proc_functions.on_item_match` ([source](functions.md#h-check_proc_functions-on_item_match))
- `child_buff_template` = weapon_trait_bespoke_combataxe_p3_consecutive_hits_increases_stagger_child
- `child_duration` = 2
- `class_name` = weapon_trait_target_number_parent_proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_hit` = 1
- `proc_func` = `buff_utils.consecutive_hits_proc_func` ([source](functions.md#h-buff_utils-consecutive_hits_proc_func))
- `stacks_to_remove` = 0

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.melee_impact_modifier` | 0.14 | 0.16 | 0.18 | 0.2 |

---

## Uncanny Strike

- Item: `content/items/traits/bespoke_combataxe_p3/stacking_rending_on_weakspot`
- Trait template: `weapon_trait_bespoke_combataxe_p3_stacking_rending_on_weakspot`
- Mechanism: `proc_buff`, `triggered by on_hit`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: Hitting an enemy's weakspot applies 2 stacks of 2.5% Brittleness. Duration 5 seconds. 16 max stacks. 
- Tier 2: Hitting an enemy's weakspot applies 4 stacks of 2.5% Brittleness. Duration 5 seconds. 16 max stacks. 
- Tier 3: Hitting an enemy's weakspot applies 6 stacks of 2.5% Brittleness. Duration 5 seconds. 16 max stacks. 
- Tier 4: Hitting an enemy's weakspot applies 8 stacks of 2.5% Brittleness. Duration 5 seconds. 16 max stacks. 

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| max_stacks | 16 | 16 | 16 | 16 |
| rending | 2.5% | 2.5% | 2.5% | 2.5% |
| stacks | 2 | 4 | 6 | 8 |
| time | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_combataxe_p3_stacking_rending_on_weakspot_parent`:

- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_combataxe_p3_stacking_rending_on_weakspot_parent`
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
| `target_buff_data.num_stacks_on_proc` | 2 | 4 | 6 | 8 |

---
