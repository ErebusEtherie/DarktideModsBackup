# crowbar_p1

Kind: melee. Weapons in the game files: `crowbar_p1_m1`.

12 blessings. Tier 1 is the base value and tier 4 the maximum. Weapon names are only known for weapons in `loadouts.json`.

## (no in-game name) chained_hits_increases_power

- Item: none in the exported item list (a template with no in-game name)
- Trait template: `weapon_trait_bespoke_crowbar_p1_chained_hits_increases_power`
- Mechanism: `adds a child stack on on_sweep_finish`, `triggered by on_sweep_finish`, `weapon_trait_activated_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description: none exported.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| power_level | +2% | +3% | +4% | +5% |
| stacks | 10 | 10 | 10 | 10 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_crowbar_p1_chained_hits_increases_power_parent`:

- `add_child_proc_events.on_sweep_finish`: 1
- `child_buff_template`: weapon_trait_bespoke_crowbar_p1_chained_hits_increases_power_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 10
- `proc_events.on_sweep_finish`: 1
- `stacks_to_remove`: 10
- `stat_buffs.melee_power_level_modifier`: 0.02 / 0.03 / 0.04 / 0.05  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_crowbar_p1_chained_hits_increases_power_parent`
Template as defined in the game files (before any tier override):

- `active_proc_func.on_sweep_finish` = function ([source](functions.md#f-base_weapon_trait_buff_templates-147))
- `add_child_proc_events.on_sweep_finish` = 1
- `child_buff_template` = weapon_trait_bespoke_crowbar_p1_chained_hits_increases_power_child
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

## (no in-game name) stacking_increase_impact_on_hit

- Item: none in the exported item list (a template with no in-game name)
- Trait template: `weapon_trait_bespoke_crowbar_p1_stacking_increase_impact_on_hit`
- Mechanism: `adds a child stack on on_hit`, `triggered by on_hit`, `weapon_trait_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description: none exported.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| impact | +19% | +21% | +23% | +25% |
| stacks | 5 | 5 | 5 | 5 |
| time | 3.5 | 3.5 | 3.5 | 3.5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_crowbar_p1_stacking_increase_impact_on_hit_parent`:

- `add_child_proc_events.on_hit`: 1
- `check_proc_func`: `check_proc_functions.on_item_match` ([source](functions.md#h-check_proc_functions-on_item_match))
- `child_buff_template`: weapon_trait_bespoke_crowbar_p1_stacking_increase_impact_on_hit_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1
- `stacks_to_remove`: 5
- `stat_buffs.melee_impact_modifier`: 0.19 / 0.21 / 0.23 / 0.25  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_crowbar_p1_stacking_increase_impact_on_hit_parent`
Template as defined in the game files (before any tier override):

- `add_child_proc_events.on_hit` = 1
- `allow_proc_while_active` = true
- `check_proc_func` = `check_proc_functions.on_item_match` ([source](functions.md#h-check_proc_functions-on_item_match))
- `child_buff_template` = weapon_trait_bespoke_crowbar_p1_stacking_increase_impact_on_hit_child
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

## (no in-game name) staggered_targets_receive_increased_stagger_debuff

- Item: none in the exported item list (a template with no in-game name)
- Trait template: `weapon_trait_bespoke_crowbar_p1_staggered_targets_receive_increased_stagger_debuff`
- Mechanism: `proc_buff`, `triggered by on_hit`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description: none exported.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| impact | +10% | +10% | +10% | +10% |
| stacks | 1 | 2 | 3 | 4 |
| time | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_crowbar_p1_staggered_targets_receive_increased_stagger_debuff`:

- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_crowbar_p1_staggered_targets_receive_increased_stagger_debuff`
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

## All or Nothing

- Item: `content/items/traits/bespoke_crowbar_p1/power_bonus_scaled_on_stamina`
- Trait template: `weapon_trait_bespoke_crowbar_p1_power_bonus_scaled_on_stamina`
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

Buff `weapon_trait_bespoke_crowbar_p1_power_bonus_scaled_on_stamina`:

- `conditional_stat_buffs.melee_power_level_modifier`: 0.05 / 0.06 / 0.07 / 0.08  (tier 1 / 2 / 3 / 4)
- `conditional_stat_buffs.power_level_modifier`: 0.1
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_crowbar_p1_power_bonus_scaled_on_stamina`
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

## Bash

- Item: `content/items/traits/bespoke_crowbar_p1/crit_chance_on_push`
- Trait template: `weapon_trait_bespoke_crowbar_p1_crit_chance_on_push`
- Mechanism: `proc_buff`, `triggered by on_push_finish`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +5% Critical Chance for 3s on Pushing Enemies. 
- Tier 2: +7.5% Critical Chance for 3s on Pushing Enemies. 
- Tier 3: +10% Critical Chance for 3s on Pushing Enemies. 
- Tier 4: +12.5% Critical Chance for 3s on Pushing Enemies. 

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| crit_chance | +5% | +7.5% | +10% | +12.5% |
| time | 3 | 3 | 3 | 3 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_crowbar_p1_crit_chance_on_push`:

- `active_duration`: 3
- `check_proc_func`: function ([source](functions.md#f-weapon_traits_bespoke_crowbar_p1_buff_templates-135))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_push_finish`: 1
- `proc_stat_buffs.melee_critical_strike_chance`: 0.05 / 0.075 / 0.1 / 0.125  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_crowbar_p1_crit_chance_on_push`
Template as defined in the game files (before any tier override):

- `active_duration` = 3
- `allow_proc_while_active` = true
- `check_proc_func` = function ([source](functions.md#f-weapon_traits_bespoke_crowbar_p1_buff_templates-135))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_push_finish` = 1
- `proc_stat_buffs.melee_critical_strike_chance` = 0.01

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `proc_stat_buffs.melee_critical_strike_chance` | 0.05 | 0.075 | 0.1 | 0.125 |

---

## Can Opener

- Item: `content/items/traits/bespoke_crowbar_p1/armor_rending_bayonette`
- Trait template: `weapon_trait_bespoke_crowbar_p1_targets_receive_rending_debuff_on_weapon_special` (paired by placeholders and 2 families, because the item list does not name its template: check the numbers in game)
- Mechanism: `proc_buff`, `triggered by on_hit`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: Hitting an enemy while in secondary mode gives them 1 stacks of 2.5% Brittleness. Debuff lasts for 5 seconds and can have a maximum of 16 stacks.
- Tier 2: Hitting an enemy while in secondary mode gives them 2 stacks of 2.5% Brittleness. Debuff lasts for 5 seconds and can have a maximum of 16 stacks.
- Tier 3: Hitting an enemy while in secondary mode gives them 3 stacks of 2.5% Brittleness. Debuff lasts for 5 seconds and can have a maximum of 16 stacks.
- Tier 4: Hitting an enemy while in secondary mode gives them 4 stacks of 2.5% Brittleness. Debuff lasts for 5 seconds and can have a maximum of 16 stacks.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| max_stacks | 16 | 16 | 16 | 16 |
| rending | 2.5% | 2.5% | 2.5% | 2.5% |
| stacks | 1 | 2 | 3 | 4 |
| time | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_crowbar_p1_targets_receive_rending_debuff_on_weapon_special`:

- `check_proc_func`: function ([source](functions.md#f-weapon_traits_bespoke_crowbar_p1_buff_templates-110))
- `conditional_proc_func`: `conditional_functions.melee_weapon_special_active` ([source](functions.md#h-conditional_functions-melee_weapon_special_active))
- `proc_events.on_hit`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_crowbar_p1_targets_receive_rending_debuff_on_weapon_special`
Template as defined in the game files (before any tier override):

- `check_proc_func` = function ([source](functions.md#f-weapon_traits_bespoke_crowbar_p1_buff_templates-110))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.melee_weapon_special_active` ([source](functions.md#h-conditional_functions-melee_weapon_special_active))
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

## Limbsplitter

- Item: `content/items/traits/bespoke_crowbar_p1/power_bonus_on_first_attack`
- Trait template: `weapon_trait_bespoke_crowbar_p1_power_bonus_on_first_attack`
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

Buff `weapon_trait_bespoke_crowbar_p1_power_bonus_on_first_attack`:

- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_switch_stat_buffs_func`: function ([source](functions.md#f-base_weapon_trait_buff_templates-965))
- `proc_events.on_hit`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_crowbar_p1_power_bonus_on_first_attack`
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

## Opportunist

- Item: `content/items/traits/bespoke_crowbar_p1/armor_penetration_against_staggered`
- Trait template: `weapon_trait_bespoke_crowbar_p1_rending_vs_staggered` (paired by placeholders and 9 families, because the item list does not name its template: check the numbers in game)
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +10% Melee Rending vs Staggered Enemies.
- Tier 2: +15% Melee Rending vs Staggered Enemies.
- Tier 3: +20% Melee Rending vs Staggered Enemies.
- Tier 4: +25% Melee Rending vs Staggered Enemies.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| rending | +10% | +15% | +20% | +25% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_crowbar_p1_rending_vs_staggered`:

- `conditional_stat_buffs.melee_rending_vs_staggered_multiplier`: 0.1 / 0.15 / 0.2 / 0.25  (tier 1 / 2 / 3 / 4)
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_crowbar_p1_rending_vs_staggered`
Template as defined in the game files (before any tier override):

- `class_name` = buff
- `conditional_stat_buffs.melee_rending_vs_staggered_multiplier` = 0.1
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `hide_icon_in_hud` = true
- `max_stacks` = 1
- `predicted` = false

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `conditional_stat_buffs.melee_rending_vs_staggered_multiplier` | 0.1 | 0.15 | 0.2 | 0.25 |

---

## Superiority

- Item: `content/items/traits/bespoke_crowbar_p1/elite_kills_grants_stackable_power`
- Trait template: `weapon_trait_bespoke_crowbar_p1_elite_kills_grants_stackable_power`
- Mechanism: `adds a child stack on on_kill`, `triggered by on_kill`, `weapon_trait_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +5% Strength for 7 s on Elite and Specialist Kill. Stacks 3 times, deteriorating one at a time.
- Tier 2: +7.5% Strength for 7 s on Elite and Specialist Kill. Stacks 3 times, deteriorating one at a time.
- Tier 3: +10% Strength for 7 s on Elite and Specialist Kill. Stacks 3 times, deteriorating one at a time.
- Tier 4: +12.5% Strength for 7 s on Elite and Specialist Kill. Stacks 3 times, deteriorating one at a time.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| power_level | +5% | +7.5% | +10% | +12.5% |
| stacks | 3 | 3 | 3 | 3 |
| time | 7 | 7 | 7 | 7 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_crowbar_p1_elite_kills_grants_stackable_power_parent`:

- `add_child_proc_events.on_kill`: 1
- `child_buff_template`: weapon_trait_bespoke_crowbar_p1_elite_kills_grants_stackable_power_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_kill`: 1
- `specific_check_proc_funcs.on_kill`: `check_proc_functions.on_elite_or_special_kill` ([source](functions.md#h-check_proc_functions-on_elite_or_special_kill))
- `stacks_to_remove`: 1
- `stat_buffs.power_level_modifier`: 0.05 / 0.075 / 0.1 / 0.125  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_crowbar_p1_elite_kills_grants_stackable_power_parent`
Template as defined in the game files (before any tier override):

- `add_child_proc_events.on_kill` = 1
- `allow_proc_while_active` = true
- `child_buff_template` = weapon_trait_bespoke_crowbar_p1_elite_kills_grants_stackable_power_child
- `child_duration` = 7
- `class_name` = weapon_trait_parent_proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_kill` = 1
- `specific_check_proc_funcs.on_kill` = `check_proc_functions.on_elite_or_special_kill` ([source](functions.md#h-check_proc_functions-on_elite_or_special_kill))
- `stacks_to_remove` = 1

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.power_level_modifier` | 0.05 | 0.075 | 0.1 | 0.125 |

---

## Take a Swing

- Item: `content/items/traits/bespoke_crowbar_p1/increased_weakspot_damage_on_push`
- Trait template: `weapon_trait_bespoke_crowbar_p1_increased_weakspot_damage_on_push`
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

Buff `weapon_trait_bespoke_crowbar_p1_increased_weakspot_damage_on_push`:

- `active_duration`: 3
- `check_proc_func`: function ([source](functions.md#f-weapon_traits_bespoke_crowbar_p1_buff_templates-37))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_push_finish`: 1
- `proc_stat_buffs.weakspot_damage`: 0.45 / 0.5 / 0.55 / 0.6  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_crowbar_p1_increased_weakspot_damage_on_push`
Template as defined in the game files (before any tier override):

- `active_duration` = 3
- `allow_proc_while_active` = true
- `check_proc_func` = function ([source](functions.md#f-weapon_traits_bespoke_crowbar_p1_buff_templates-37))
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

## Trauma

- Item: `content/items/traits/bespoke_crowbar_p1/consecutive_hits_increases_stagger`
- Trait template: `weapon_trait_bespoke_crowbar_p1_consecutive_hits_increases_stagger`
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

Buff `weapon_trait_bespoke_crowbar_p1_consecutive_hits_increases_stagger_parent`:

- `check_proc_func`: `check_proc_functions.on_item_match` ([source](functions.md#h-check_proc_functions-on_item_match))
- `child_buff_template`: weapon_trait_bespoke_crowbar_p1_consecutive_hits_increases_stagger_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1
- `stacks_to_remove`: 0
- `stat_buffs.melee_impact_modifier`: 0.14 / 0.16 / 0.18 / 0.2  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_crowbar_p1_consecutive_hits_increases_stagger_parent`
Template as defined in the game files (before any tier override):

- `allow_proc_while_active` = true
- `check_proc_func` = `check_proc_functions.on_item_match` ([source](functions.md#h-check_proc_functions-on_item_match))
- `child_buff_template` = weapon_trait_bespoke_crowbar_p1_consecutive_hits_increases_stagger_child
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

## Unstoppable Force

- Item: `content/items/traits/bespoke_crowbar_p1/pass_past_armor_on_heavy_attack`
- Trait template: `weapon_trait_bespoke_crowbar_p1_pass_past_armor_on_heavy_attack`
- Mechanism: `proc_buff`, `triggered by on_sweep_finish`, `triggered by on_sweep_start`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Fully Charged Heavy Attacks ignore Enemy Hit Mass and have +2.5% Damage.
- Tier 2: Fully Charged Heavy Attacks ignore Enemy Hit Mass and have +5% Damage.
- Tier 3: Fully Charged Heavy Attacks ignore Enemy Hit Mass and have +7.5% Damage.
- Tier 4: Fully Charged Heavy Attacks ignore Enemy Hit Mass and have +10% Damage.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| damage | +2.5% | +5% | +7.5% | +10% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_crowbar_p1_pass_past_armor_on_heavy_attack`:

- `conditional_keywords[1]`: ignore_armor_aborts_attack
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func`: function ([source](functions.md#f-weapon_traits_bespoke_crowbar_p1_buff_templates-60))
- `keywords[1]`: fully_charged_attacks_infinite_cleave
- `proc_events.on_sweep_finish`: 1
- `proc_events.on_sweep_start`: 1
- `stat_buffs.melee_fully_charged_damage`: 0.025 / 0.05 / 0.075 / 0.1  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_crowbar_p1_pass_past_armor_on_heavy_attack`
Template as defined in the game files (before any tier override):

- `check_active_func` = function ([source](functions.md#f-weapon_traits_bespoke_crowbar_p1_buff_templates-74))
- `class_name` = proc_buff
- `conditional_keywords[1]` = ignore_armor_aborts_attack
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func` = function ([source](functions.md#f-weapon_traits_bespoke_crowbar_p1_buff_templates-60))
- `force_predicted_proc` = true
- `keywords[1]` = fully_charged_attacks_infinite_cleave
- `predicted` = false
- `proc_events.on_sweep_finish` = 1
- `proc_events.on_sweep_start` = 1
- `specific_proc_func.on_sweep_finish` = function ([source](functions.md#f-weapon_traits_bespoke_crowbar_p1_buff_templates-70))
- `specific_proc_func.on_sweep_start` = function ([source](functions.md#f-weapon_traits_bespoke_crowbar_p1_buff_templates-65))
- `stat_buffs.melee_fully_charged_damage` = 0.025

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.melee_fully_charged_damage` | 0.025 | 0.05 | 0.075 | 0.1 |

---
