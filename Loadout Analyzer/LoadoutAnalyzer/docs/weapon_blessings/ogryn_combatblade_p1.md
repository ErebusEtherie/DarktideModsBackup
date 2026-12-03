# ogryn_combatblade_p1

Kind: melee. Weapons in the game files: `ogryn_combatblade_p1_m1`, `ogryn_combatblade_p1_m2` (Bull Butcher Mk III Cleaver), `ogryn_combatblade_p1_m3`.

9 blessings. Tier 1 is the base value and tier 4 the maximum. Weapon names are only known for weapons in `loadouts.json`.

## Bash

- Item: `content/items/traits/bespoke_ogryn_combatblade_p1/crit_chance_on_push`
- Trait template: `weapon_trait_bespoke_ogryn_combatblade_p1_crit_chance_on_push`
- Mechanism: `proc_buff`, `triggered by on_push_finish`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +7.5% Critical Chance for 3s on Pushing Enemies. 
- Tier 2: +10% Critical Chance for 3s on Pushing Enemies. 
- Tier 3: +12.5% Critical Chance for 3s on Pushing Enemies. 
- Tier 4: +15% Critical Chance for 3s on Pushing Enemies. 

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| crit_chance | +7.5% | +10% | +12.5% | +15% |
| time | 3 | 3 | 3 | 3 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_combatblade_p1_crit_chance_on_push`:

- `active_duration`: 3
- `check_proc_func`: function ([source](functions.md#f-weapon_traits_bespoke_ogryn_combatblade_p1_buff_templates-26))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_push_finish`: 1
- `proc_stat_buffs.melee_critical_strike_chance`: 0.075 / 0.1 / 0.125 / 0.15  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_combatblade_p1_crit_chance_on_push`
Template as defined in the game files (before any tier override):

- `active_duration` = 3
- `allow_proc_while_active` = true
- `check_proc_func` = function ([source](functions.md#f-weapon_traits_bespoke_ogryn_combatblade_p1_buff_templates-26))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_push_finish` = 1
- `proc_stat_buffs.melee_critical_strike_chance` = 0.01

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `proc_stat_buffs.melee_critical_strike_chance` | 0.075 | 0.1 | 0.125 | 0.15 |

---

## Confident Strike

- Item: `content/items/traits/bespoke_ogryn_combatblade_p1/toughness_recovery_on_chained_attacks`
- Trait template: `weapon_trait_bespoke_ogryn_combatblade_p1_toughness_recovery_on_chained_attacks`
- Mechanism: `proc_buff`, `triggered by on_sweep_finish`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: +5% toughness on Chained Hit.
- Tier 2: +6% toughness on Chained Hit.
- Tier 3: +7% toughness on Chained Hit.
- Tier 4: +8% toughness on Chained Hit.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| toughness | +5% | +6% | +7% | +8% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_combatblade_p1_toughness_recovery_on_chained_attacks`:

- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `proc_events.on_sweep_finish`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_combatblade_p1_toughness_recovery_on_chained_attacks`
Template as defined in the game files (before any tier override):

- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks` = 1
- `predicted` = false
- `proc_events.on_sweep_finish` = 1
- `proc_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-723))
- `start_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-720))
- `toughness_fixed_percentage` = 0.05

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `toughness_fixed_percentage` | 0.05 | 0.06 | 0.07 | 0.08 |

---

## Devastating Strike

- Item: `content/items/traits/bespoke_ogryn_combatblade_p1/infinite_melee_cleave_on_crit`
- Trait template: `weapon_trait_bespoke_ogryn_combatblade_p1_infinite_melee_cleave_on_crit`
- Mechanism: `proc_buff`, `triggered by on_hit`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +65% Cleave for 5 seconds on Critical Hit.
- Tier 2: +70% Cleave for 5 seconds on Critical Hit.
- Tier 3: +75% Cleave for 5 seconds on Critical Hit.
- Tier 4: +80% Cleave for 5 seconds on Critical Hit.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| hit_mass | +65% | +70% | +75% | +80% |
| time | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_combatblade_p1_infinite_melee_cleave_on_crit`:

- `active_duration`: 5
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1
- `proc_stat_buffs.max_hit_mass_attack_modifier`: 0.5
- `stat_buffs.max_hit_mass_attack_modifier`: 0.65 / 0.7 / 0.75 / 0.8  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_combatblade_p1_infinite_melee_cleave_on_crit`
Template as defined in the game files (before any tier override):

- `active_duration` = 5
- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_hit` = 1
- `proc_stat_buffs.max_hit_mass_attack_modifier` = 0.5

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.max_hit_mass_attack_modifier` | 0.65 | 0.7 | 0.75 | 0.8 |

---

## Momentum

- Item: `content/items/traits/bespoke_ogryn_combatblade_p1/toughness_recovery_on_multiple_hits`
- Trait template: `weapon_trait_bespoke_ogryn_combatblade_p1_toughness_recovery_on_multiple_hits`
- Mechanism: `proc_buff`, `triggered by on_hit`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: Hitting at least 3 enemies with an attack, restores +12% toughness.
- Tier 2: Hitting at least 3 enemies with an attack, restores +13% toughness.
- Tier 3: Hitting at least 3 enemies with an attack, restores +14% toughness.
- Tier 4: Hitting at least 3 enemies with an attack, restores +15% toughness.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| multiple_hit | 3 | 3 | 3 | 3 |
| toughness | +12% | +13% | +14% | +15% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_combatblade_p1_toughness_recovery_on_multiple_hits`:

- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `cooldown_duration`: 0.12
- `proc_events.on_hit`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_combatblade_p1_toughness_recovery_on_multiple_hits`
Template as defined in the game files (before any tier override):

- `buff_data.replenish_percentage` = 0.5
- `buff_data.required_num_hits` = 3
- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `cooldown_duration` = 0.12
- `predicted` = false
- `proc_events.on_hit` = 1
- `proc_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-767))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `buff_data.replenish_percentage` | 0.12 | 0.13 | 0.14 | 0.15 |

Tier overrides that are the same on every tier:

- `buff_data.required_num_hits` = 3

---

## Savage Sweep

- Item: `content/items/traits/bespoke_ogryn_combatblade_p1/increased_attack_cleave_on_multiple_hits`
- Trait template: `weapon_trait_bespoke_ogryn_combatblade_p1_increased_attack_cleave_on_multiple_hits`
- Mechanism: `proc_buff`, `triggered by on_hit`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Hitting at least 3 enemies with an attack, increases your cleave by +140% for 3 seconds.
- Tier 2: Hitting at least 3 enemies with an attack, increases your cleave by +160% for 3 seconds.
- Tier 3: Hitting at least 3 enemies with an attack, increases your cleave by +180% for 3 seconds.
- Tier 4: Hitting at least 3 enemies with an attack, increases your cleave by +200% for 3 seconds.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| cleave | +140% | +160% | +180% | +200% |
| multiple_hit | 3 | 3 | 3 | 3 |
| time | 3 | 3 | 3 | 3 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_combatblade_p1_increased_attack_cleave_on_multiple_hits`:

- `active_duration`: 3
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1
- `proc_stat_buffs.max_hit_mass_attack_modifier`: 0.5
- `stat_buffs.max_hit_mass_attack_modifier`: 1.4 / 1.6 / 1.8 / 2  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_combatblade_p1_increased_attack_cleave_on_multiple_hits`
Template as defined in the game files (before any tier override):

- `active_duration` = 3
- `allow_proc_while_active` = true
- `buff_data.required_num_hits` = 3
- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_hit` = 1
- `proc_stat_buffs.max_hit_mass_attack_modifier` = 0.5

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.max_hit_mass_attack_modifier` | 1.4 | 1.6 | 1.8 | 2 |

---

## Slaughterer

- Item: `content/items/traits/bespoke_ogryn_combatblade_p1/increase_power_on_kill`
- Trait template: `weapon_trait_bespoke_ogryn_combatblade_p1_increase_power_on_kill`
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

Buff `weapon_trait_bespoke_ogryn_combatblade_p1_increase_power_on_kill_parent`:

- `add_child_proc_events.on_kill`: 1
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `child_buff_template`: weapon_trait_bespoke_ogryn_combatblade_p1_increase_power_on_kill_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_kill`: 1
- `stacks_to_remove`: 5
- `stat_buffs.power_level_modifier`: 0.05 / 0.06 / 0.07 / 0.08  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_combatblade_p1_increase_power_on_kill_parent`
Template as defined in the game files (before any tier override):

- `add_child_proc_events.on_kill` = 1
- `allow_proc_while_active` = true
- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `child_buff_template` = weapon_trait_bespoke_ogryn_combatblade_p1_increase_power_on_kill_child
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

## Tenderiser

- Item: `content/items/traits/bespoke_ogryn_combatblade_p1/increased_power_on_weapon_special_follow_up_hits`
- Trait template: `weapon_trait_bespoke_ogryn_combatblade_p1_increased_power_on_weapon_special_follow_up_hits`
- Mechanism: `proc_buff`, `triggered by on_hit`, `triggered by on_sweep_finish`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: After hitting an enemy with your Weapon Special attack, your next melee attacks will have +15% increased Melee Strength.
- Tier 2: After hitting an enemy with your Weapon Special attack, your next melee attacks will have +20% increased Melee Strength.
- Tier 3: After hitting an enemy with your Weapon Special attack, your next melee attacks will have +25% increased Melee Strength.
- Tier 4: After hitting an enemy with your Weapon Special attack, your next melee attacks will have +30% increased Melee Strength.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| power | +15% | +20% | +25% | +30% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_combatblade_p1_increased_power_on_weapon_special_follow_up_hits`:

- `conditional_stat_buffs.melee_power_level_modifier`: 0.1
- `conditional_stat_buffs_func`: function ([source](functions.md#f-weapon_traits_bespoke_ogryn_combatblade_p1_buff_templates-45))
- `proc_events.on_hit`: 1
- `proc_events.on_sweep_finish`: 1
- `stat_buffs.melee_power_level_modifier`: 0.15 / 0.2 / 0.25 / 0.3  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_combatblade_p1_increased_power_on_weapon_special_follow_up_hits`
Template as defined in the game files (before any tier override):

- `check_active_func` = function ([source](functions.md#f-weapon_traits_bespoke_ogryn_combatblade_p1_buff_templates-69))
- `class_name` = proc_buff
- `conditional_stat_buffs.melee_power_level_modifier` = 0.1
- `conditional_stat_buffs_func` = function ([source](functions.md#f-weapon_traits_bespoke_ogryn_combatblade_p1_buff_templates-45))
- `force_predicted_proc` = true
- `predicted` = false
- `proc_events.on_hit` = 1
- `proc_events.on_sweep_finish` = 1
- `specific_proc_func.on_hit` = function ([source](functions.md#f-weapon_traits_bespoke_ogryn_combatblade_p1_buff_templates-49))
- `specific_proc_func.on_sweep_finish` = function ([source](functions.md#f-weapon_traits_bespoke_ogryn_combatblade_p1_buff_templates-59))
- `visual_stack_count` = function ([source](functions.md#f-weapon_traits_bespoke_ogryn_combatblade_p1_buff_templates-72))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.melee_power_level_modifier` | 0.15 | 0.2 | 0.25 | 0.3 |

---

## Thrust

- Item: `content/items/traits/bespoke_ogryn_combatblade_p1/power_bonus_based_on_charge_time`
- Trait template: `weapon_trait_bespoke_ogryn_combatblade_p1_windup_increases_power` (paired by placeholders and 15 families, because the item list does not name its template: check the numbers in game)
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

Buff `weapon_trait_bespoke_ogryn_combatblade_p1_windup_increases_power_parent`:

- `add_child_proc_events.on_windup_trigger`: 1
- `child_buff_template`: weapon_trait_bespoke_ogryn_combatblade_p1_windup_increases_power_child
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

#### Buff `weapon_trait_bespoke_ogryn_combatblade_p1_windup_increases_power_parent`
Template as defined in the game files (before any tier override):

- `add_child_proc_events.on_windup_trigger` = 1
- `allow_proc_while_active` = true
- `child_buff_template` = weapon_trait_bespoke_ogryn_combatblade_p1_windup_increases_power_child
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

## Unstoppable Force

- Item: `content/items/traits/bespoke_ogryn_combatblade_p1/pass_past_armor_on_heavy_attack`
- Trait template: `weapon_trait_bespoke_ogryn_combatblade_p1_pass_past_armor_on_heavy_attack`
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

Buff `weapon_trait_bespoke_ogryn_combatblade_p1_pass_past_armor_on_heavy_attack`:

- `conditional_keywords[1]`: ignore_armor_aborts_attack
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func`: function ([source](functions.md#f-weapon_traits_bespoke_ogryn_combatblade_p1_buff_templates-93))
- `keywords[1]`: fully_charged_attacks_infinite_cleave
- `proc_events.on_sweep_finish`: 1
- `proc_events.on_sweep_start`: 1
- `stat_buffs.melee_fully_charged_damage`: 0.025 / 0.05 / 0.075 / 0.1  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_combatblade_p1_pass_past_armor_on_heavy_attack`
Template as defined in the game files (before any tier override):

- `check_active_func` = function ([source](functions.md#f-weapon_traits_bespoke_ogryn_combatblade_p1_buff_templates-107))
- `class_name` = proc_buff
- `conditional_keywords[1]` = ignore_armor_aborts_attack
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func` = function ([source](functions.md#f-weapon_traits_bespoke_ogryn_combatblade_p1_buff_templates-93))
- `force_predicted_proc` = true
- `keywords[1]` = fully_charged_attacks_infinite_cleave
- `predicted` = false
- `proc_events.on_sweep_finish` = 1
- `proc_events.on_sweep_start` = 1
- `specific_proc_func.on_sweep_finish` = function ([source](functions.md#f-weapon_traits_bespoke_ogryn_combatblade_p1_buff_templates-103))
- `specific_proc_func.on_sweep_start` = function ([source](functions.md#f-weapon_traits_bespoke_ogryn_combatblade_p1_buff_templates-98))
- `stat_buffs.melee_fully_charged_damage` = 0.025

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.melee_fully_charged_damage` | 0.025 | 0.05 | 0.075 | 0.1 |

---
